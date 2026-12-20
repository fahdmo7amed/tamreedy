-- تمريضي 1.7: تفضيل النوع (ممرض/ممرضة) + فلترة التوزيع جوه الداتابيز.

-- 1) النوع في البروفايل
alter table public.profiles add column if not exists gender text;
alter table public.profiles drop constraint if exists profiles_gender_check;
alter table public.profiles add constraint profiles_gender_check check (gender is null or gender in ('male','female'));

-- 2) تفضيل المريض على الطلب
alter table public.requests add column if not exists preferred_gender text not null default 'any';
alter table public.requests drop constraint if exists requests_preferred_gender_check;
alter table public.requests add constraint requests_preferred_gender_check check (preferred_gender in ('male','female','any'));

-- 3) التوزيع: الممرض بيشوف الطلبات اللي تفضيلها 'any' أو مطابق لنوعه
create or replace function public.nurse_pending(
  p_lat double precision default null,
  p_lng double precision default null,
  p_wide boolean default false
)
returns table (
  id uuid,
  governorate text,
  markaz text,
  service_type text,
  created_at timestamptz,
  has_location boolean,
  distance_km double precision
)
language sql
stable
security definer
set search_path = public
as $$
  with me as (
    select
      public.staff_governorate() as gov,
      public.staff_status() as st,
      (select p.markaz from public.profiles p where p.user_id = auth.uid()) as mz,
      (select p.gender from public.profiles p where p.user_id = auth.uid()) as gd
  )
  select
    r.id,
    r.governorate,
    r.markaz,
    r.service_type,
    r.created_at,
    (r.lat is not null and r.lng is not null) as has_location,
    case
      when p_lat is not null and p_lng is not null and r.lat is not null and r.lng is not null then
        6371 * 2 * asin(sqrt(
          power(sin(radians(r.lat - p_lat) / 2), 2) +
          cos(radians(p_lat)) * cos(radians(r.lat)) * power(sin(radians(r.lng - p_lng) / 2), 2)
        ))
      else null
    end as distance_km
  from public.requests r
  cross join me
  where me.st = 'approved'
    and r.status = 'pending'
    and (r.preferred_gender = 'any' or (me.gd is not null and r.preferred_gender = me.gd))
    and (
      case
        when p_wide then
          r.governorate = me.gov
          or exists (
            select 1 from public.governorate_neighbours n
            where n.governorate = me.gov and n.neighbour = r.governorate
          )
        else
          r.markaz is not null and r.markaz = me.mz
      end
    )
  order by distance_km nulls last, r.created_at desc;
$$;
revoke all on function public.nurse_pending(double precision, double precision, boolean) from public;
grant execute on function public.nurse_pending(double precision, double precision, boolean) to authenticated;

-- 4) الممرض يعدّل نوعه في بروفايله
create or replace function public.update_my_profile(
  p_full_name text default null,
  p_phone text default null,
  p_governorate text default null,
  p_markaz text default null,
  p_gender text default null
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_gender is not null and p_gender not in ('male','female') then
    return false;
  end if;
  update public.profiles p
  set full_name = coalesce(p_full_name, p.full_name),
      phone = coalesce(p_phone, p.phone),
      governorate = coalesce(p_governorate, p.governorate),
      markaz = coalesce(p_markaz, p.markaz),
      gender = coalesce(p_gender, p.gender)
  where p.user_id = auth.uid();
  return found;
end;
$$;
revoke all on function public.update_my_profile(text, text, text, text, text) from public;
grant execute on function public.update_my_profile(text, text, text, text, text) to authenticated;

-- 5) المشرف يعدّل النوع في الممرضين
create or replace function public.admin_update_nurse(
  p_user_id uuid,
  p_full_name text default null,
  p_phone text default null,
  p_governorate text default null,
  p_markaz text default null,
  p_status text default null,
  p_gender text default null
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
  if p_gender is not null and p_gender not in ('male', 'female') then
    return false;
  end if;
  update public.profiles p
  set full_name = coalesce(p_full_name, p.full_name),
      phone = coalesce(p_phone, p.phone),
      governorate = coalesce(p_governorate, p.governorate),
      markaz = coalesce(p_markaz, p.markaz),
      status = coalesce(p_status, p.status),
      gender = coalesce(p_gender, p.gender)
  where p.user_id = p_user_id;
  return found;
end;
$$;
revoke all on function public.admin_update_nurse(uuid, text, text, text, text, text, text) from public;
grant execute on function public.admin_update_nurse(uuid, text, text, text, text, text, text) to authenticated;

-- 6) المشرف يعدّل تفضيل النوع على الطلب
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
  p_status text default null,
  p_preferred_gender text default null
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
  if p_preferred_gender is not null and p_preferred_gender not in ('male', 'female', 'any') then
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
      preferred_gender = coalesce(p_preferred_gender, r.preferred_gender),
      updated_at = now()
  where r.id = p_id;
  return found;
end;
$$;
revoke all on function public.admin_update_request(uuid, text, text, text, text, text, text, text, double precision, double precision, text, text) from public;
grant execute on function public.admin_update_request(uuid, text, text, text, text, text, text, text, double precision, double precision, text, text) to authenticated;
