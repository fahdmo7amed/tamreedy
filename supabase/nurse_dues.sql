-- تمريضي 1.12: مستحقات الممرض الأسبوعية (نصيب المنصة) + إيقاف تلقائي عند التأخير.

-- 1) الأعمدة
alter table public.requests add column if not exists commission_settled_at timestamptz;
alter table public.profiles add column if not exists suspended_reason text;
alter table public.profiles add column if not exists suspended_at timestamptz;

create index if not exists requests_nurse_commission_idx
  on public.requests (nurse_id, commission_settled_at);

-- 2) الإعدادات
insert into public.app_settings (key, value) values
  ('nurse_dues_enforce', 'true'::jsonb),
  ('nurse_dues_grace_days', '7'::jsonb)
on conflict (key) do nothing;

-- 3) نصيب المنصة المستحق لممرضة معيّنة، مقسّم على أسابيع تبدأ الأحد.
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
      -- بداية الأسبوع (الأحد) لليوم اللي اتعمل فيه الطلب
      (date_trunc('week', r.created_at::date + interval '1 day') - interval '1 day')::date as week_start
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

-- 4) الفحص اللي التطبيق بينده: بيوقّف/بيرجّع الممرضة ويبيرجع حالتها ومستحقاتها.
create or replace function public.nurse_dues_check()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_role text;
  v_status text;
  v_reason text;
  v_info jsonb;
  v_late int;
  v_grace int;
  v_enforce boolean;
begin
  if v_uid is null then
    return jsonb_build_object('status', 'anon');
  end if;

  select role, status, suspended_reason into v_role, v_status, v_reason
  from public.profiles where user_id = v_uid;

  if v_role is null or v_role <> 'nurse' then
    return jsonb_build_object('status', coalesce(v_status, ''), 'role', coalesce(v_role, ''));
  end if;

  v_info := public.nurse_dues_calc(v_uid);
  v_late := (v_info ->> 'days_late')::int;
  v_grace := (v_info ->> 'grace_days')::int;
  v_enforce := (v_info ->> 'enforce')::boolean;

  if v_enforce and v_status = 'approved' and v_late > v_grace then
    update public.profiles
      set status = 'suspended',
          suspended_reason = 'مستحقات متأخرة',
          suspended_at = now()
    where user_id = v_uid;
    v_status := 'suspended';
    v_reason := 'مستحقات متأخرة';
  elsif v_status = 'suspended' and coalesce(v_reason, '') = 'مستحقات متأخرة'
        and ((v_info ->> 'total_due')::numeric <= 0 or not v_enforce or v_late <= v_grace) then
    update public.profiles
      set status = 'approved', suspended_reason = null, suspended_at = null
    where user_id = v_uid;
    v_status := 'approved';
    v_reason := null;
  end if;

  return v_info || jsonb_build_object(
    'status', v_status,
    'suspended_reason', v_reason,
    'role', v_role
  );
end;
$$;
revoke all on function public.nurse_dues_check() from public;
grant execute on function public.nurse_dues_check() to authenticated;

-- 5) للمشرف: مستحقات أي ممرضة.
create or replace function public.admin_nurse_dues(p_user_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    return jsonb_build_object('error', 'not_admin');
  end if;
  return public.nurse_dues_calc(p_user_id)
    || jsonb_build_object(
         'status', coalesce((select status from public.profiles where user_id = p_user_id), ''),
         'suspended_reason', (select suspended_reason from public.profiles where user_id = p_user_id)
       );
end;
$$;
revoke all on function public.admin_nurse_dues(uuid) from public;
grant execute on function public.admin_nurse_dues(uuid) to authenticated;

-- 6) «تم السداد»: المشرف بيعلّم المستحقات مدفوعة، والممرضة بترجع معتمدة.
create or replace function public.admin_settle_nurse_dues(p_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_count int := 0;
  v_restored boolean := false;
begin
  if not public.is_admin() then
    return jsonb_build_object('error', 'not_admin');
  end if;

  update public.requests r
    set commission_settled_at = now()
  where r.nurse_id = p_user_id
    and r.status in ('completed', 'done')
    and r.commission_settled_at is null;
  get diagnostics v_count = row_count;

  update public.profiles p
    set status = 'approved', suspended_reason = null, suspended_at = null
  where p.user_id = p_user_id
    and p.role = 'nurse'
    and p.status = 'suspended'
    and coalesce(p.suspended_reason, '') = 'مستحقات متأخرة';
  v_restored := found;

  return jsonb_build_object('settled_requests', v_count, 'restored', v_restored);
end;
$$;
revoke all on function public.admin_settle_nurse_dues(uuid) from public;
grant execute on function public.admin_settle_nurse_dues(uuid) to authenticated;
