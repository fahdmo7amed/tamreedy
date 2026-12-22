-- تمريضي 1.11.0: دخول المريض بجوجل — إيميل على صف المريض + دالة تحفظه.
alter table public.patients add column if not exists email text;

drop function if exists public.save_patient(uuid, text, text, text, text, text);
create or replace function public.save_patient(
  p_device_id uuid,
  p_name text,
  p_phone text,
  p_governorate text default null,
  p_markaz text default null,
  p_address text default null,
  p_email text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.patients (id, name, phone, email, governorate, markaz, address, updated_at)
  values (p_device_id, coalesce(p_name, ''), coalesce(p_phone, ''),
          nullif(btrim(coalesce(p_email, '')), ''), p_governorate, p_markaz, p_address, now())
  on conflict (id) do update
    set name = coalesce(nullif(excluded.name, ''), public.patients.name),
        phone = coalesce(nullif(excluded.phone, ''), public.patients.phone),
        email = coalesce(excluded.email, public.patients.email),
        governorate = coalesce(excluded.governorate, public.patients.governorate),
        markaz = coalesce(excluded.markaz, public.patients.markaz),
        address = coalesce(excluded.address, public.patients.address),
        updated_at = now();
  return p_device_id;
end;
$$;
revoke all on function public.save_patient(uuid, text, text, text, text, text, text) from public;
grant execute on function public.save_patient(uuid, text, text, text, text, text, text) to anon, authenticated;

-- ملف المريض بتاعه هو (للدخول بجوجل من جهاز جديد).
create or replace function public.my_patient_profile()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select to_jsonb(x) from (
    select p.id, p.name, p.phone, p.email, p.governorate, p.markaz, p.address
    from public.patients p
    where auth.uid() is not null and p.id = auth.uid()
  ) x;
$$;
revoke all on function public.my_patient_profile() from public;
grant execute on function public.my_patient_profile() to authenticated;
