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
  total_xp integer
)
language sql
security definer
set search_path = public
as $$
  with paid as (
    select
      p.user_id,
      p.submitted_at,
      c.title,
      c.category,
      c.xp_reward
    from public.proofs p
    join public.cards c on c.id = p.card_id
    where p.validated = true
      and p.user_id <> auth.uid()
  ),
  ranked_users as (
    select
      paid.user_id,
      count(*)::int as paid_challenges,
      coalesce(sum(paid.xp_reward), 0)::int as total_xp,
      dense_rank() over (
        order by sum(paid.xp_reward) desc, count(*) desc, max(paid.submitted_at) asc
      )::int as rank_position
    from paid
    group by paid.user_id
  )
  select
    ranked_users.rank_position,
    coalesce(
      nullif(auth_users.raw_user_meta_data->>'display_name', ''),
      nullif(auth_users.raw_user_meta_data->>'full_name', ''),
      split_part(auth_users.email, '@', 1),
      'Jogador'
    ) as player_name,
    paid.title as card_title,
    paid.category as card_category,
    paid.xp_reward,
    paid.submitted_at,
    ranked_users.paid_challenges,
    ranked_users.total_xp
  from paid
  join ranked_users on ranked_users.user_id = paid.user_id
  left join auth.users auth_users on auth_users.id = paid.user_id
  order by ranked_users.rank_position asc, paid.submitted_at desc
  limit least(greatest(p_limit, 1), 100);
$$;
