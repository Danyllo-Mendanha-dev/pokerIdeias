create extension if not exists pgcrypto;

create table if not exists public.cards (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null,
  category text not null,
  xp_reward integer not null check (xp_reward > 0),
  is_active boolean not null default true,
  created_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.user_progress (
  user_id uuid primary key references auth.users (id) on delete cascade,
  xp_total integer not null default 0 check (xp_total >= 0 and xp_total < 100),
  level integer not null default 1 check (level >= 1),
  streak_days integer not null default 0 check (streak_days >= 0),
  last_card_id uuid references public.cards (id) on delete set null,
  last_completed_at timestamptz,
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.user_draws (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  card_id uuid not null references public.cards (id) on delete restrict,
  drawn_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.proofs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  card_id uuid not null references public.cards (id) on delete restrict,
  storage_url text not null,
  submitted_at timestamptz not null default timezone('utc', now()),
  validated boolean not null default true
);

create index if not exists idx_cards_active on public.cards (is_active);
create index if not exists idx_user_draws_user_drawn_at on public.user_draws (user_id, drawn_at desc);
create index if not exists idx_proofs_user_submitted_at on public.proofs (user_id, submitted_at desc);

insert into storage.buckets (id, name, public)
values ('proofs', 'proofs', true)
on conflict (id) do nothing;

alter table public.cards enable row level security;
alter table public.user_progress enable row level security;
alter table public.user_draws enable row level security;
alter table public.proofs enable row level security;

drop policy if exists "cards readable by authenticated users" on public.cards;
create policy "cards readable by authenticated users"
on public.cards
for select
to authenticated
using (is_active = true);

drop policy if exists "user_progress read own" on public.user_progress;
create policy "user_progress read own"
on public.user_progress
for select
to authenticated
using (auth.uid() = user_id);

drop policy if exists "user_progress insert own" on public.user_progress;
create policy "user_progress insert own"
on public.user_progress
for insert
to authenticated
with check (auth.uid() = user_id);

drop policy if exists "user_progress update own" on public.user_progress;
create policy "user_progress update own"
on public.user_progress
for update
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "user_draws read own" on public.user_draws;
create policy "user_draws read own"
on public.user_draws
for select
to authenticated
using (auth.uid() = user_id);

drop policy if exists "user_draws insert own" on public.user_draws;
create policy "user_draws insert own"
on public.user_draws
for insert
to authenticated
with check (auth.uid() = user_id);

drop policy if exists "proofs read own" on public.proofs;
create policy "proofs read own"
on public.proofs
for select
to authenticated
using (auth.uid() = user_id);

drop policy if exists "proofs insert own" on public.proofs;
create policy "proofs insert own"
on public.proofs
for insert
to authenticated
with check (auth.uid() = user_id);

drop policy if exists "proofs bucket upload own folder" on storage.objects;
create policy "proofs bucket upload own folder"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'proofs'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "proofs bucket read own folder" on storage.objects;
create policy "proofs bucket read own folder"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'proofs'
  and (storage.foldername(name))[1] = auth.uid()::text
);

create or replace function public.ensure_user_progress()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.user_progress (user_id)
  values (new.id)
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists trg_on_auth_user_created_progress on auth.users;
create trigger trg_on_auth_user_created_progress
after insert on auth.users
for each row execute procedure public.ensure_user_progress();

create or replace function public.enforce_daily_draw_limit()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_draw_count integer;
begin
  select count(*)::int
  into v_draw_count
  from public.user_draws
  where user_id = new.user_id
    and drawn_at >= timezone('utc', now()) - interval '24 hours';

  if v_draw_count >= 3 then
    raise exception 'Daily draw limit exceeded';
  end if;

  return new;
end;
$$;

drop trigger if exists trg_enforce_daily_draw_limit on public.user_draws;
create trigger trg_enforce_daily_draw_limit
before insert on public.user_draws
for each row execute procedure public.enforce_daily_draw_limit();

create or replace function public.get_draw_limit_status()
returns table (
  draws_used integer,
  draws_remaining integer,
  can_draw boolean,
  reset_at timestamptz
)
language sql
security definer
set search_path = public
as $$
  with recent_draws as (
    select drawn_at
    from public.user_draws
    where user_id = auth.uid()
      and drawn_at >= timezone('utc', now()) - interval '24 hours'
    order by drawn_at asc
  ),
  draws as (
    select count(*)::int as total, min(drawn_at) as first_draw_at
    from recent_draws
  )
  select
    draws.total as draws_used,
    greatest(0, 3 - draws.total) as draws_remaining,
    draws.total < 3 as can_draw,
    case
      when draws.total = 0 then timezone('utc', now()) + interval '24 hours'
      else draws.first_draw_at + interval '24 hours'
    end as reset_at
  from draws;
$$;

create or replace function public.get_random_card()
returns table (
  id uuid,
  title text,
  description text,
  category text,
  xp_reward integer,
  is_active boolean
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_draw_count integer;
begin
  select count(*)::int
  into v_draw_count
  from public.user_draws
  where user_id = auth.uid()
    and drawn_at >= timezone('utc', now()) - interval '24 hours';

  if v_draw_count >= 3 then
    raise exception 'Daily draw limit exceeded';
  end if;

  return query
  select c.id, c.title, c.description, c.category, c.xp_reward, c.is_active
  from public.cards c
  where c.is_active = true
  order by random()
  limit 1;
end;
$$;

create or replace function public.submit_proof_and_apply_xp(
  p_card_id uuid,
  p_public_url text
)
returns table (
  proof_id uuid,
  public_url text,
  updated_xp integer,
  updated_level integer,
  streak_days integer,
  jackpot_awarded boolean,
  jackpot_bonus_xp integer
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_card_xp integer;
  v_current_xp integer;
  v_current_level integer;
  v_last_completed_at timestamptz;
  v_current_streak integer;
  v_new_streak integer;
  v_bonus integer := 0;
  v_proof_id uuid := gen_random_uuid();
  v_active_card_id uuid;
  v_latest_drawn_at timestamptz;
  v_existing_proof_id uuid;
  v_awarded_xp integer;
  v_level_gain integer;
  v_remaining_xp integer;
begin
  if v_user_id is null then
    raise exception 'User not authenticated';
  end if;

  insert into public.user_progress (user_id)
  values (v_user_id)
  on conflict (user_id) do nothing;

  select c.xp_reward
  into v_card_xp
  from public.cards c
  where c.id = p_card_id
    and c.is_active = true;

  if v_card_xp is null then
    raise exception 'Card not found';
  end if;

  select up.xp_total, up.level, up.streak_days, up.last_completed_at, up.last_card_id
  into v_current_xp, v_current_level, v_current_streak, v_last_completed_at, v_active_card_id
  from public.user_progress up
  where up.user_id = v_user_id
  for update;

  if v_active_card_id is null then
    raise exception 'No active challenge to pay';
  end if;

  if v_active_card_id <> p_card_id then
    raise exception 'This card is not the active challenge';
  end if;

  select max(ud.drawn_at)
  into v_latest_drawn_at
  from public.user_draws ud
  where ud.user_id = v_user_id
    and ud.card_id = p_card_id;

  if v_latest_drawn_at is null then
    raise exception 'No draw record found for this challenge';
  end if;

  select p.id
  into v_existing_proof_id
  from public.proofs p
  where p.user_id = v_user_id
    and p.card_id = p_card_id
    and p.submitted_at >= v_latest_drawn_at
  order by p.submitted_at desc
  limit 1;

  if v_existing_proof_id is not null then
    raise exception 'Challenge already paid';
  end if;

  if v_last_completed_at is null then
    v_new_streak := 1;
  elsif (timezone('utc', now())::date - v_last_completed_at::date) = 1 then
    v_new_streak := v_current_streak + 1;
  elsif timezone('utc', now())::date = v_last_completed_at::date then
    v_new_streak := greatest(v_current_streak, 1);
  else
    v_new_streak := 1;
  end if;

  if v_new_streak > 0 and mod(v_new_streak, 3) = 0 then
    v_bonus := 50;
  end if;

  v_awarded_xp := v_card_xp + v_bonus;
  v_level_gain := (v_current_xp + v_awarded_xp) / 100;
  v_remaining_xp := mod(v_current_xp + v_awarded_xp, 100);

  insert into public.proofs (id, user_id, card_id, storage_url, validated)
  values (v_proof_id, v_user_id, p_card_id, p_public_url, true);

  update public.user_progress up
  set xp_total = v_remaining_xp,
      level = greatest(1, up.level + v_level_gain),
      streak_days = v_new_streak,
      last_card_id = null,
      last_completed_at = timezone('utc', now()),
      updated_at = timezone('utc', now())
  where up.user_id = v_user_id
  returning up.xp_total, up.level, up.streak_days
  into updated_xp, updated_level, streak_days;

  proof_id := v_proof_id;
  public_url := p_public_url;
  jackpot_awarded := v_bonus > 0;
  jackpot_bonus_xp := v_bonus;

  return next;
end;
$$;

create or replace function public.get_paid_challenge_history(
  p_limit integer default 25
)
returns table (
  rank_position integer,
  player_name text,
  card_title text,
  card_category text,
  xp_reward integer,
  submitted_at timestamptz,
  paid_challenges integer,
  total_xp integer,
  times_paid integer
)
language sql
security definer
set search_path = public
as $$
  with paid as (
    select
      p.user_id,
      p.card_id,
      p.submitted_at,
      c.title,
      c.category,
      c.xp_reward
    from public.proofs p
    join public.cards c on c.id = p.card_id
    where p.validated = true
      and p.user_id = auth.uid()
  ),
  grouped_cards as (
    select
      paid.user_id,
      paid.card_id,
      max(paid.title) as title,
      max(paid.category) as category,
      max(paid.xp_reward)::int as xp_reward,
      max(paid.submitted_at) as submitted_at,
      count(*)::int as times_paid,
      coalesce(sum(paid.xp_reward), 0)::int as card_total_xp
    from paid
    group by paid.user_id, paid.card_id
  ),
  ranked_cards as (
    select
      grouped_cards.*,
      dense_rank() over (
        order by grouped_cards.card_total_xp desc, grouped_cards.times_paid desc, grouped_cards.submitted_at desc
      )::int as rank_position
    from grouped_cards
  )
  select
    ranked_cards.rank_position,
    coalesce(
      nullif(auth_users.raw_user_meta_data->>'display_name', ''),
      nullif(auth_users.raw_user_meta_data->>'full_name', ''),
      split_part(auth_users.email, '@', 1),
      'Jogador'
    ) as player_name,
    ranked_cards.title as card_title,
    ranked_cards.category as card_category,
    ranked_cards.xp_reward,
    ranked_cards.submitted_at,
    ranked_cards.times_paid as paid_challenges,
    ranked_cards.card_total_xp as total_xp,
    ranked_cards.times_paid
  from ranked_cards
  left join auth.users auth_users on auth_users.id = ranked_cards.user_id
  order by ranked_cards.rank_position asc, ranked_cards.submitted_at desc
  limit least(greatest(p_limit, 1), 100);
$$;

insert into public.cards (title, description, category, xp_reward)
select seed.title, seed.description, seed.category, seed.xp_reward
from (
  values
    ('Blefe Criativo', 'Tire uma foto de algo comum sob um angulo inesperado.', 'Criatividade', 40),
    ('Mao Vencedora', 'Organize seu setup ou mesa de trabalho e registre o antes/depois.', 'Produtividade', 30),
    ('All-In de Foco', 'Complete 25 minutos de concentracao profunda e comprove o timer.', 'Foco', 35),
    ('Call da Coragem', 'Envie uma mensagem que voce vem adiando e registre a confirmacao do envio.', 'Coragem', 45),
    ('Royal Flush de Ideias', 'Liste cinco ideias novas para um projeto e fotografe o rascunho.', 'Criatividade', 35),
    ('Mesa Limpa', 'Organize uma area pequena do seu ambiente e fotografe o antes/depois.', 'Produtividade', 30),
    ('Blind de Gratidao', 'Escreva tres motivos de gratidao do dia e registre a anotacao.', 'Bem-estar', 25),
    ('Sequencia de Foco', 'Complete duas rodadas de 15 minutos de foco e fotografe o timer final.', 'Foco', 50)
) as seed(title, description, category, xp_reward)
where not exists (
  select 1
  from public.cards c
  where lower(c.title) = lower(seed.title)
);
