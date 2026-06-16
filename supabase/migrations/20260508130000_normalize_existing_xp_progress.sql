update public.user_progress
set level = greatest(level, (xp_total / 100) + 1),
    xp_total = mod(xp_total, 100),
    updated_at = timezone('utc', now())
where xp_total >= 100;

alter table public.user_progress
drop constraint if exists user_progress_xp_total_check;

alter table public.user_progress
add constraint user_progress_xp_total_check
check (xp_total >= 0 and xp_total < 100);
