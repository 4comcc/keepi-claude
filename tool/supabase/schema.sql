-- Keepi: مخطط Supabase (schema public) كما هو في المشروع ktvuggfqjwpcenjnqhlh.
-- صُدِّر للقراءة من كتالوج Postgres في 2026-12-03 (استعلام قراءة فقط).
-- للمرجع وإعادة البناء؛ لا تشغّله على المشروع الحالي (الجداول موجودة).
-- ملاحظة: items.type لا يقبل 'video': الفيديو يُستنتج من الرابط (Item.kind)
-- والنوع المخزَّن دائماً text أو link أو image.

-- ───────────── الجداول

create table public.app_events (
  id bigint generated always as identity not null,
  name text not null,
  build text,
  created_at timestamp with time zone not null default now(),
  constraint app_events_build_check CHECK (((build IS NULL) OR (length(build) <= 16))),
  constraint app_events_name_check CHECK ((name = ANY (ARRAY['first_open'::text, 'first_save'::text, 'return_d1'::text, 'return_d7'::text, 'return_d30'::text]))),
  constraint app_events_pkey PRIMARY KEY (id)
);

create table public.entitlements (
  user_id uuid not null,
  plan text not null default 'free'::text,
  premium_until timestamp with time zone,
  constraint entitlements_pkey PRIMARY KEY (user_id),
  constraint entitlements_plan_check CHECK ((plan = ANY (ARRAY['free'::text, 'monthly'::text, 'yearly'::text]))),
  constraint entitlements_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

create table public.items (
  id text not null,
  user_id uuid not null default auth.uid(),
  type text not null,
  content text not null,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  pinned boolean not null default false,
  fav boolean not null default false,
  ws text,
  tags jsonb not null default '[]'::jsonb,
  deleted boolean not null default false,
  constraint items_pkey PRIMARY KEY (id),
  constraint items_type_check CHECK ((type = ANY (ARRAY['text'::text, 'link'::text, 'image'::text]))),
  constraint items_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

create table public.workspaces (
  id text not null,
  user_id uuid not null default auth.uid(),
  name text not null,
  updated_at timestamp with time zone not null default now(),
  deleted boolean not null default false,
  constraint workspaces_pkey PRIMARY KEY (id),
  constraint workspaces_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

-- ───────────── الفهارس

CREATE INDEX items_user_updated ON public.items USING btree (user_id, updated_at);

CREATE INDEX ws_user_updated ON public.workspaces USING btree (user_id, updated_at);

-- ───────────── أمان الصفوف (RLS)

alter table public.app_events enable row level security;
alter table public.entitlements enable row level security;
alter table public.items enable row level security;
alter table public.workspaces enable row level security;

create policy "insert events" on public.app_events as PERMISSIVE for INSERT to anon,authenticated with check (true);

create policy "read own entitlement" on public.entitlements as PERMISSIVE for SELECT to authenticated using ((user_id = auth.uid()));

create policy "own items" on public.items as PERMISSIVE for ALL to authenticated using ((user_id = auth.uid())) with check ((user_id = auth.uid()));

create policy "own workspaces" on public.workspaces as PERMISSIVE for ALL to authenticated using ((user_id = auth.uid())) with check ((user_id = auth.uid()));

-- ───────────── الدوال

CREATE OR REPLACE FUNCTION public.delete_my_account()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth'
AS $function$
declare
  uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'not authenticated';
  end if;
  delete from public.items       where user_id = uid;
  delete from public.workspaces  where user_id = uid;
  delete from auth.users         where id = uid;
end;
$function$
;

-- حد الخطة المجانية: 500 عنصر غير محذوف، إلا لمن لديه premium_until في المستقبل.
CREATE OR REPLACE FUNCTION public.enforce_item_limit()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare n int; prem boolean;
begin
  select coalesce(premium_until > now(), false) into prem
    from public.entitlements where user_id = new.user_id;
  if coalesce(prem,false) then return new; end if;
  select count(*) into n from public.items
    where user_id = new.user_id and deleted = false and id <> new.id;
  if n >= 500 and new.deleted = false then
    raise exception 'FREE_LIMIT_REACHED';
  end if;
  return new;
end $function$
;

CREATE OR REPLACE FUNCTION public.handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  insert into public.entitlements(user_id) values (new.id) on conflict do nothing;
  return new;
end $function$
;

-- ───────────── المشغّلات

CREATE TRIGGER items_limit BEFORE INSERT OR UPDATE ON public.items FOR EACH ROW EXECUTE FUNCTION enforce_item_limit();

-- على جدول auth.users (خارج public):
CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION handle_new_user();

-- ───────────── الصلاحيات (الافتراضية في Supabase؛ RLS هي التي تقيّد الوصول)

grant INSERT on public.app_events to anon;
grant INSERT on public.app_events to authenticated;
grant SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER on public.entitlements to anon;
grant SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER on public.entitlements to authenticated;
grant SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER on public.items to anon;
grant SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER on public.items to authenticated;
grant SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER on public.workspaces to anon;
grant SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER on public.workspaces to authenticated;
