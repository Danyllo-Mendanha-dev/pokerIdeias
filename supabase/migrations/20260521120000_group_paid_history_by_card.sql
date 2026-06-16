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
