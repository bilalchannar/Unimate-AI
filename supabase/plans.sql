-- Free, Plus and Pro. Run once in the Supabase SQL editor, after records.sql and
-- hardening.sql. It changes no saved record and can be run again safely.
--
-- Students can read the plans and their own use. Only the server, with the
-- secret key, can record a payment or start a plan.

-- Prices are in rupees. To change a price or a limit later, update the row:
--   update public.plans set month_price = 349 where id = 'plus';
create table if not exists public.plans (
  id text primary key,
  rank int not null unique,
  month_price int not null check (month_price >= 0),
  semester_price int not null check (semester_price >= 0),
  tutor int not null check (tutor >= 0),
  materials int not null check (materials >= 0),
  study_plans int not null check (study_plans >= 0),
  reports int not null check (reports >= 0),
  pdf_pages int not null check (pdf_pages between 1 and 100),
  quiz_questions int not null check (quiz_questions between 5 and 20),
  storage_mb int not null check (storage_mb > 0),
  pdf_export boolean not null
);
insert into public.plans values
  ('free', 0, 0, 0, 50, 3, 2, 0, 20, 10, 50, false),
  ('plus', 1, 299, 1199, 150, 15, 10, 0, 60, 20, 500, true),
  ('pro', 2, 699, 2799, 400, 30, 20, 5, 100, 20, 2048, true)
on conflict (id) do nothing;

-- A student without a row, or with one that has ended, is on the free plan.
create table if not exists public.subscriptions (
  owner_id uuid primary key references auth.users on delete cascade,
  plan text not null references public.plans check (plan <> 'free'),
  started_at timestamptz not null,
  ends_at timestamptz not null,
  check (ends_at > started_at)
);

create table if not exists public.ai_usage (
  owner_id uuid not null references auth.users on delete cascade,
  kind text not null check (kind in ('tutor', 'materials', 'study_plans', 'reports')),
  period_start timestamptz not null,
  used int not null check (used > 0),
  primary key (owner_id, kind, period_start)
);

-- A payment outlives its account, without saying whose it was.
create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid references auth.users on delete set null,
  plan text not null references public.plans check (plan <> 'free'),
  months int not null check (months in (1, 5)),
  amount int not null check (amount > 0),
  currency text not null default 'PKR',
  is_test boolean not null,
  tracker text not null unique,
  status text not null default 'pending' check (status in ('pending', 'paid')),
  created_at timestamptz not null default now(),
  paid_at timestamptz
);
create index if not exists payments_by_student on public.payments (owner_id, created_at desc);

alter table public.plans enable row level security;
alter table public.subscriptions enable row level security;
alter table public.ai_usage enable row level security;
alter table public.payments enable row level security;
revoke all on public.plans, public.subscriptions, public.ai_usage, public.payments
  from public, anon, authenticated;
grant select on public.plans, public.subscriptions, public.ai_usage to service_role;
grant select, insert on public.payments to service_role;

-- The plan of a student now, and the month its limits count for. A paid month
-- starts on the day of the payment, a free month on the first in Pakistan.
create or replace function public.plan_of(student uuid)
returns table (plan text, ends_at timestamptz, period_start timestamptz, period_end timestamptz)
language sql stable security definer set search_path = '' as $$
  with paid as (
    select s.plan, s.ends_at, s.started_at,
      (select max(n) from generate_series(0, 240) as n
       where s.started_at + make_interval(months => n) <= now()) as months
    from public.subscriptions s
    where s.owner_id = student and s.started_at <= now() and s.ends_at > now()
  )
  select p.plan, p.ends_at,
    p.started_at + make_interval(months => p.months),
    least(p.ends_at, p.started_at + make_interval(months => p.months + 1))
  from paid p
  union all
  select 'free', null,
    date_trunc('month', now() at time zone 'Asia/Karachi') at time zone 'Asia/Karachi',
    (date_trunc('month', now() at time zone 'Asia/Karachi') + interval '1 month') at time zone 'Asia/Karachi'
  where not exists (select 1 from paid)
$$;

create or replace function public.stored_bytes(student uuid)
returns bigint language sql stable security definer set search_path = '' as $$
  select coalesce(sum((o.metadata->>'size')::bigint), 0)::bigint
  from storage.objects o
  where o.bucket_id = 'unimate-files' and o.name like student::text || '/%'
$$;

-- What the app and the server ask: the plan, what is used, and all plans.
create or replace function public.my_plan()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  me uuid := auth.uid();
  mine record;
begin
  if me is null then
    raise exception 'permission denied: sign in first' using errcode = '42501';
  end if;
  select * into mine from public.plan_of(me);
  return jsonb_build_object(
    'plan', mine.plan,
    'endsAt', mine.ends_at,
    'periodEnds', mine.period_end,
    'usage', (select coalesce(jsonb_object_agg(u.kind, u.used), '{}') from public.ai_usage u
              where u.owner_id = me and u.period_start = mine.period_start),
    'storageUsed', public.stored_bytes(me),
    'plans', (select jsonb_agg(to_jsonb(p) order by p.rank) from public.plans p)
  );
end $$;

-- The server calls this with the student's own sign-in after each answer. A
-- student who calls it directly only uses up more of the own limit.
create or replace function public.count_ai_use(category text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then
    raise exception 'permission denied: sign in first' using errcode = '42501';
  end if;
  insert into public.ai_usage as u (owner_id, kind, period_start, used)
  select auth.uid(), category, p.period_start, 1 from public.plan_of(auth.uid()) p
  on conflict (owner_id, kind, period_start) do update set used = u.used + 1;
end $$;

-- Starts or extends the plan of a payment, once. Buying the same plan again
-- adds to its end. Moving to another plan turns the days that are left into
-- days of the new plan, at their value.
create or replace function public.activate_payment(payment uuid)
returns boolean language plpgsql security definer set search_path = '' as $$
declare
  bought public.payments;
  active public.subscriptions;
  extra interval := interval '0';
begin
  update public.payments set status = 'paid', paid_at = now()
  where id = payment and status = 'pending' and owner_id is not null
  returning * into bought;
  if not found then
    return false;
  end if;
  -- Two payments of one student wait for each other.
  perform pg_advisory_xact_lock(hashtextextended(bought.owner_id::text, 0));
  select * into active from public.subscriptions
  where owner_id = bought.owner_id and ends_at > now() for update;
  if not found then
    insert into public.subscriptions values
      (bought.owner_id, bought.plan, now(), now() + make_interval(months => bought.months))
    on conflict (owner_id) do update
      set plan = excluded.plan, started_at = excluded.started_at, ends_at = excluded.ends_at;
  elsif active.plan = bought.plan then
    update public.subscriptions set ends_at = ends_at + make_interval(months => bought.months)
    where owner_id = bought.owner_id;
  else
    select (active.ends_at - now()) * (old.month_price::float8 / new.month_price) into extra
    from public.plans old, public.plans new
    where old.id = active.plan and new.id = bought.plan;
    update public.subscriptions
    set plan = bought.plan, ends_at = now() + make_interval(months => bought.months) + extra
    where owner_id = bought.owner_id;
  end if;
  return true;
end $$;

-- A file may be added while there is space left. Files that are already saved
-- stay, whatever the plan. A profile photo never counts as too much.
create or replace function public.has_file_space()
returns boolean language sql stable security definer set search_path = '' as $$
  select public.stored_bytes(auth.uid()) < p.storage_mb * 1024::bigint * 1024
  from public.plan_of(auth.uid()) now_on join public.plans p on p.id = now_on.plan
$$;
drop policy if exists unimate_files_space on storage.objects;
create policy unimate_files_space on storage.objects as restrictive for insert to authenticated
with check (bucket_id <> 'unimate-files' or public.has_file_space()
  or name in (auth.uid()::text || '/profile/avatar.png', auth.uid()::text || '/profile/avatar.jpg'));

revoke execute on function public.plan_of, public.stored_bytes, public.my_plan,
  public.count_ai_use, public.activate_payment, public.has_file_space
  from public, anon, authenticated;
grant execute on function public.my_plan, public.count_ai_use, public.has_file_space to authenticated;
grant execute on function public.activate_payment to service_role;

-- The weekly report is saved like every other record of the student.
alter table public.student_records drop constraint if exists student_records_kind_check;
alter table public.student_records add constraint student_records_kind_check
check (kind in ('students', 'courses', 'attendance', 'planner_tasks', 'resources',
  'academic_records', 'saved_notes', 'saved_summaries', 'quizzes', 'quiz_attempts',
  'study_plans', 'weekly_reports'));
