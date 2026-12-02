-- حذف الحساب من داخل التطبيق: يحذف بيانات المستخدم ثم حسابه.
-- شغّله في Supabase > SQL Editor. جرّبه بحساب تجريبي قبل الاعتماد عليه.
-- ملاحظة: يفترض أن الجدولين items و workspaces فيهما عمود user_id. إن كانت أسماء
-- الأعمدة/الجداول مختلفة (أو توجد جداول أخرى بها بيانات المستخدم) فعدّل الدالة.
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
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
$$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
