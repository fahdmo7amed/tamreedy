-- تمريضي 1.8: طريقة الدفع (تسجيل بس — مفيش بوابة دفع ولا بيانات كارت).

alter table public.requests add column if not exists payment_method text not null default 'cash';
alter table public.requests drop constraint if exists requests_payment_method_check;
alter table public.requests add constraint requests_payment_method_check
  check (payment_method in ('cash', 'wallet', 'instapay', 'visa'));

-- المشرف يعدّل طريقة الدفع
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
  p_preferred_gender text default null,
  p_payment_method text default null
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
  if p_payment_method is not null and p_payment_method not in ('cash', 'wallet', 'instapay', 'visa') then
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
      payment_method = coalesce(p_payment_method, r.payment_method),
      updated_at = now()
  where r.id = p_id;
  return found;
end;
$$;
revoke all on function public.admin_update_request(uuid, text, text, text, text, text, text, text, double precision, double precision, text, text, text) from public;
grant execute on function public.admin_update_request(uuid, text, text, text, text, text, text, text, double precision, double precision, text, text, text) to authenticated;

-- الحسابات: تفصيل طرق الدفع + طريقة الدفع في كل صف
create or replace function public.admin_accounts()
returns jsonb
language sql stable security definer set search_path = public as $$
  select case when not public.is_admin() then null::jsonb else jsonb_build_object(
    'today', coalesce((select sum(service_price) from public.requests r where r.status in ('completed','done') and r.created_at >= date_trunc('day', now())), 0),
    'month', coalesce((select sum(service_price) from public.requests r where r.status in ('completed','done') and r.created_at >= date_trunc('month', now())), 0),
    'all_time', coalesce((select sum(service_price) from public.requests r where r.status in ('completed','done')), 0),
    'owed_to_nurses', coalesce((select sum(nurse_share_amount) from public.requests r where r.status in ('completed','done') and r.paid_nurse_at is null), 0),
    'uncollected', coalesce((select sum(service_price) from public.requests r where r.status in ('completed','done') and r.collected_at is null), 0),
    'by_payment', coalesce((
      select jsonb_object_agg(t.pm, t.total) from (
        select r.payment_method as pm, coalesce(sum(coalesce(r.service_price, 0)), 0) as total
        from public.requests r
        where r.status in ('completed','done')
        group by r.payment_method
      ) t
    ), '{}'::jsonb),
    'rows', coalesce((
      select jsonb_agg(x) from (
        select r.id, r.patient_name, r.service_type, r.governorate, r.markaz, r.nurse_name,
               r.created_at, r.service_price, r.nurse_share_amount, r.platform_share_amount,
               r.collected_at, r.paid_nurse_at, r.payment_method,
               r.items_total, r.total_amount
        from public.requests r
        where r.status in ('completed','done')
        order by r.created_at desc limit 300
      ) x
    ), '[]'::jsonb)
  ) end;
$$;
revoke all on function public.admin_accounts() from public;
grant execute on function public.admin_accounts() to authenticated;
