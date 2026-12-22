-- تمريضي 1.12: وقت إقفال الزيارة (completed_at) — أساس حساب تأخير المستحقات.

alter table public.requests add column if not exists completed_at timestamptz;

-- إقفال الزيارة: بيسجّل وقت الإقفال مع لقطة الأسعار زي الأول.
create or replace function public.complete_request(p_id uuid)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_price numeric;
  v_type text;
  v_value numeric;
  v_nurse numeric;
begin
  select s.price, s.nurse_share_type, s.nurse_share_value
    into v_price, v_type, v_value
  from public.services s
  where s.name = (select r.service_type from public.requests r where r.id = p_id)
  limit 1;

  v_price := coalesce(v_price, 0);
  v_nurse := case
    when v_type = 'fixed' then coalesce(v_value, 0)
    else round(v_price * coalesce(v_value, 0) / 100.0, 2)
  end;

  update public.requests r
  set status = 'completed',
      completed_at = coalesce(r.completed_at, now()),
      service_price = coalesce(r.service_price, v_price),
      nurse_share_amount = coalesce(r.nurse_share_amount, v_nurse),
      platform_share_amount = coalesce(r.platform_share_amount, v_price - v_nurse)
  where r.id = p_id
    and r.status = 'accepted'
    and public.staff_status() = 'approved'
    and (r.nurse_id = auth.uid() or public.is_admin());
  return found;
end;
$$;
revoke all on function public.complete_request(uuid) from public;
grant execute on function public.complete_request(uuid) to authenticated;

-- إعادة الفتح: بتشيل وقت الإقفال كمان.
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
  set status = 'accepted', rating = null, rating_note = null, rated_at = null, completed_at = null
  where r.id = p_id and r.status in ('completed', 'done');
  return found;
end;
$$;
revoke all on function public.reopen_request(uuid) from public;
grant execute on function public.reopen_request(uuid) to authenticated;

-- المستحقات بتتقادم من وقت الإقفال. الطلبات القديمة اللي مالهاش وقت إقفال
-- بنستخدم وقت إنشائها كبديل، عشان المستحقات القديمة ما تفضلش معلّقة للأبد.
create or replace function public.nurse_dues_calc(p_nurse uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_total numeric := 0;
  v_oldest date;
  v_due date;
  v_grace int := 7;
  v_enforce boolean := true;
  v_weeks jsonb := '[]'::jsonb;
begin
  select coalesce((select (value #>> '{}')::int from public.app_settings where key = 'nurse_dues_grace_days'), 7)
    into v_grace;
  select coalesce((select (value #>> '{}')::boolean from public.app_settings where key = 'nurse_dues_enforce'), true)
    into v_enforce;

  with rows as (
    select
      r.id,
      coalesce(r.platform_share_amount, 0) as amt,
      (date_trunc('week', coalesce(r.completed_at, r.created_at)::date + interval '1 day') - interval '1 day')::date as week_start
    from public.requests r
    where r.nurse_id = p_nurse
      and r.status in ('completed', 'done')
      and r.commission_settled_at is null
  ), agg as (
    select week_start, sum(amt) as amt from rows group by week_start
  )
  select
    coalesce(sum(amt), 0),
    min(week_start),
    coalesce(jsonb_agg(jsonb_build_object('week_start', week_start, 'due_date', week_start + 7, 'amount', amt) order by week_start), '[]'::jsonb)
  into v_total, v_oldest, v_weeks
  from agg;

  v_due := case when v_oldest is null then null else v_oldest + 7 end;

  return jsonb_build_object(
    'nurse_id', p_nurse,
    'total_due', v_total,
    'oldest_week_start', v_oldest,
    'due_date', v_due,
    'days_late', case when v_due is null then 0 else greatest(0, (current_date - v_due)) end,
    'grace_days', v_grace,
    'enforce', v_enforce,
    'weeks', v_weeks
  );
end;
$$;
revoke all on function public.nurse_dues_calc(uuid) from public;
grant execute on function public.nurse_dues_calc(uuid) to authenticated, service_role;
