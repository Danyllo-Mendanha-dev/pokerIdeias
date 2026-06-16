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
