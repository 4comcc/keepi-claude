-- قياس مجهول لـ Keepi: أحداث بلا هوية (اسم الحدث + رقم البناء + وقت الإدراج).
-- شغّله في Supabase > SQL Editor.
create table if not exists public.app_events (
  id         bigint generated always as identity primary key,
  name       text not null check (name in ('first_open','first_save','return_d1','return_d7','return_d30')),
  build      text check (build is null or length(build) <= 16),
  created_at timestamptz not null default now()
);

alter table public.app_events enable row level security;

-- الإدراج فقط (من التطبيق). لا توجد سياسة قراءة، فلا أحد يقرؤها عبر الـ API؛
-- اقرأها من SQL Editor / لوحة Supabase.
drop policy if exists "insert events" on public.app_events;
create policy "insert events" on public.app_events
  for insert to anon, authenticated with check (true);

revoke all on public.app_events from anon, authenticated;
grant insert on public.app_events to anon, authenticated;

-- أمثلة للقراءة (من SQL Editor):
--   select name, count(*) from public.app_events group by 1 order by 1;
--   -- نسبة العودة بعد 7 أيام:
--   select (select count(*) from public.app_events where name = 'return_d7')::float
--        / nullif((select count(*) from public.app_events where name = 'first_open'), 0) as d7_rate;
