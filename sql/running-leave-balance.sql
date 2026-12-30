-- Apply before deploying the continuous-balance frontend.
-- Preserve the currently displayed balance at the moment of migration.
-- Existing approved leave records are not modified.
begin;
alter table public.employees
  add column if not exists running_leave_total integer
  check (running_leave_total >= 0);

update public.employees e
set running_leave_total =
  case when e.name in ('عبدالرحمن الطلاسي', 'عبدالعزيز القضيبي') then 48 else 34 end
  + coalesce((
    select sum(l.end_date::date - l.start_date::date + 1)
    from public.leaves l
    where l.employee_id = e.id
      and l.status = 'approved'
      and extract(year from l.start_date::date) <>
          extract(year from (now() at time zone 'Asia/Riyadh')::date)
  ), 0)::integer
where e.running_leave_total is null;

alter table public.employees
  alter column running_leave_total set default 34,
  alter column running_leave_total set not null;
notify pgrst, 'reload schema';
commit;
