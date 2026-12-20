-- تمريضي 1.5.1: تعديل المشرف على الطلبات والممرضين.

alter table public.requests add column if not exists updated_at timestamptz;
alter table public.requests add column if not exists updated_by uuid;

create or replace function public.admin_update_request(
  p_id uuid,
  p_patient_name text default null,
  p_phone text default null,
  p_address text default null,
  p_governorate text default null,
  p_markaz text default null,
  p_service_type text default null,
  p_notes text default null,
  p_lat double precision default null,
  p_lng double precision default null,
  p_status text default null
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    return false;
  end if;
  if p_status is not null and p_status not in ('pending', 'accepted', 'completed', 'cancelled') then
    return false;
  end if;
  update public.requests r
  set patient_name = coalesce(p_patient_name, r.patient_name),
      phone = coalesce(p_phone, r.phone),
      address = coalesce(p_address, r.address),
      governorate = coalesce(p_governorate, r.governorate),
      markaz = coalesce(p_markaz, r.markaz),
      service_type = coalesce(p_service_type, r.service_type),
      notes = coalesce(p_notes, r.notes),
      lat = coalesce(p_lat, r.lat),
      lng = coalesce(p_lng, r.lng),
      status = coalesce(p_status, r.status),
      updated_at = now(),
      updated_by = auth.uid()
  where r.id = p_id;
  return found;
end;
$$;
revoke all on function public.admin_update_request(uuid, text, text, text, text, text, text, text, double precision, double precision, text) from public;
grant execute on function public.admin_update_request(uuid, text, text, text, text, text, text, text, double precision, double precision, text) to authenticated;

create or replace function public.admin_update_nurse(
  p_user_id uuid,
  p_full_name text default null,
  p_phone text default null,
  p_governorate text default null,
  p_markaz text default null,
  p_status text default null
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    return false;
  end if;
  if p_status is not null and p_status not in ('approved', 'pending', 'rejected', 'suspended') then
    return false;
  end if;
  update public.profiles p
  set full_name = coalesce(p_full_name, p.full_name),
      phone = coalesce(p_phone, p.phone),
      governorate = coalesce(p_governorate, p.governorate),
      markaz = coalesce(p_markaz, p.markaz),
      status = coalesce(p_status, p.status)
  where p.user_id = p_user_id and p.role = 'nurse';
  return found;
end;
$$;
revoke all on function public.admin_update_nurse(uuid, text, text, text, text, text) from public;
grant execute on function public.admin_update_nurse(uuid, text, text, text, text, text) to authenticated;

-- نتأكد إن جدول المراكز مقروء للجميع
alter table public.markaz enable row level security;
drop policy if exists "markaz read" on public.markaz;
create policy "markaz read" on public.markaz for select to anon, authenticated using (true);
grant select on public.markaz to anon, authenticated;

-- أي موظف بيعدل بياناته هو (الاسم/التليفون/المحافظة/المركز) — من غير الدور أو الحالة
create or replace function public.update_my_profile(
  p_full_name text default null,
  p_phone text default null,
  p_governorate text default null,
  p_markaz text default null
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.profiles p
  set full_name = coalesce(p_full_name, p.full_name),
      phone = coalesce(p_phone, p.phone),
      governorate = coalesce(p_governorate, p.governorate),
      markaz = coalesce(p_markaz, p.markaz)
  where p.user_id = auth.uid();
  return found;
end;
$$;
revoke all on function public.update_my_profile(text, text, text, text) from public;
grant execute on function public.update_my_profile(text, text, text, text) to authenticated;
