-- تمريضي 1.8.4: صف المريض في الداتابيز، مفتاحه رقم الجهاز (من غير باسورد ولا SMS).

create table if not exists public.patients (
  id uuid primary key,
  name text not null default '',
  phone text not null default '',
  governorate text,
  markaz text,
  address text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.patients enable row level security;
drop policy if exists "patients admin read" on public.patients;
create policy "patients admin read" on public.patients for select to authenticated using (public.is_admin());
grant select on public.patients to authenticated;
grant all on public.patients to service_role;

create or replace function public.save_patient(
  p_device_id uuid,
  p_name text,
  p_phone text,
  p_governorate text default null,
  p_markaz text default null,
  p_address text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.patients (id, name, phone, governorate, markaz, address, updated_at)
  values (p_device_id, coalesce(p_name, ''), coalesce(p_phone, ''),
          p_governorate, p_markaz, p_address, now())
  on conflict (id) do update
    set name = coalesce(nullif(excluded.name, ''), public.patients.name),
        phone = coalesce(nullif(excluded.phone, ''), public.patients.phone),
        governorate = coalesce(excluded.governorate, public.patients.governorate),
        markaz = coalesce(excluded.markaz, public.patients.markaz),
        address = coalesce(excluded.address, public.patients.address),
        updated_at = now();
  return p_device_id;
end;
$$;
revoke all on function public.save_patient(uuid, text, text, text, text, text) from public;
grant execute on function public.save_patient(uuid, text, text, text, text, text) to anon, authenticated;

-- المشرف يشوف المرضى وتاريخهم (عدد الطلبات وآخر طلب)
create or replace function public.admin_patients()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select case when not public.is_admin() then null::jsonb else coalesce((
    select jsonb_agg(x order by x.last_at desc nulls last) from (
      select pt.id, pt.name, pt.phone, pt.governorate, pt.markaz,
             (select count(*) from public.requests r where r.phone = pt.phone) as requests_count,
             (select max(r.created_at) from public.requests r where r.phone = pt.phone) as last_at
      from public.patients pt
      limit 300
    ) x
  ), '[]'::jsonb) end;
$$;
revoke all on function public.admin_patients() from public;
grant execute on function public.admin_patients() to authenticated;
