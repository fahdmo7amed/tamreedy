-- تمريضي 1.5.1: تحكم المشرف الكامل.

alter table public.profiles drop constraint if exists profiles_status_check;

-- المشرف بيغير حالة الممرض (اعتماد/رفض/إيقاف)
create or replace function public.set_nurse_status(p_user_id uuid, p_status text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    return false;
  end if;
  if p_status not in ('approved', 'rejected', 'pending', 'suspended') then
    return false;
  end if;
  update public.profiles p set status = p_status
  where p.user_id = p_user_id and p.role = 'nurse';
  return found;
end;
$$;
revoke all on function public.set_nurse_status(uuid, text) from public;
grant execute on function public.set_nurse_status(uuid, text) to authenticated;

-- حذف ممرض: البروفايل بيتشال، والحساب بيفضل بس من غير أي وصول
create or replace function public.delete_nurse(p_user_id uuid)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    return false;
  end if;
  delete from public.profiles p where p.user_id = p_user_id and p.role = 'nurse';
  return found;
end;
$$;
revoke all on function public.delete_nurse(uuid) from public;
grant execute on function public.delete_nurse(uuid) to authenticated;

-- المشرف بيمسح طلب
create or replace function public.delete_request(p_id uuid)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    return false;
  end if;
  delete from public.requests r where r.id = p_id;
  return found;
end;
$$;
revoke all on function public.delete_request(uuid) from public;
grant execute on function public.delete_request(uuid) to authenticated;

-- المشرف بيرجع طلب اتقفل بالغلط لحالة «اتاخد»
create or replace function public.reopen_request(p_id uuid)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    return false;
  end if;
  update public.requests r
  set status = 'accepted', rating = null, rating_note = null, rated_at = null
  where r.id = p_id and r.status in ('completed', 'done');
  return found;
end;
$$;
revoke all on function public.reopen_request(uuid) from public;
grant execute on function public.reopen_request(uuid) to authenticated;
