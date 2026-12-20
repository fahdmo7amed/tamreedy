-- تمريضي 1.7: سيستم الحساب (تسجيل فلوس، مش تحصيل إلكتروني).

create table if not exists public.services (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  price numeric not null default 0,
  nurse_share_type text not null default 'percent' check (nurse_share_type in ('percent', 'fixed')),
  nurse_share_value numeric not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

alter table public.services enable row level security;
drop policy if exists "services read" on public.services;
create policy "services read" on public.services for select to anon, authenticated using (true);
grant select on public.services to anon, authenticated;
grant all on public.services to service_role;

alter table public.requests add column if not exists service_price numeric;
alter table public.requests add column if not exists nurse_share_amount numeric;
alter table public.requests add column if not exists platform_share_amount numeric;
alter table public.requests add column if not exists collected_at timestamptz;
alter table public.requests add column if not exists paid_nurse_at timestamptz;

-- لقطة السعر وقت إنهاء الزيارة: تغيير السعر بعدها مبيأثرش على القديم.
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

create or replace function public.admin_mark_collected(p_id uuid, p_value boolean)
returns boolean
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then return false; end if;
  update public.requests r
  set collected_at = case when p_value then coalesce(r.collected_at, now()) else null end
  where r.id = p_id and r.status in ('completed', 'done');
  return found;
end; $$;
revoke all on function public.admin_mark_collected(uuid, boolean) from public;
grant execute on function public.admin_mark_collected(uuid, boolean) to authenticated;

create or replace function public.admin_mark_paid(p_id uuid, p_value boolean)
returns boolean
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then return false; end if;
  update public.requests r
  set paid_nurse_at = case when p_value then coalesce(r.paid_nurse_at, now()) else null end
  where r.id = p_id and r.status in ('completed', 'done');
  return found;
end; $$;
revoke all on function public.admin_mark_paid(uuid, boolean) from public;
grant execute on function public.admin_mark_paid(uuid, boolean) to authenticated;

create or replace function public.admin_upsert_service(
  p_id uuid default null,
  p_name text default null,
  p_price numeric default 0,
  p_share_type text default 'percent',
  p_share_value numeric default 0,
  p_active boolean default true
)
returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid;
begin
  if not public.is_admin() then return null; end if;
  if p_name is null or btrim(p_name) = '' then return null; end if;
  if p_share_type not in ('percent', 'fixed') then return null; end if;
  if p_id is null then
    insert into public.services (name, price, nurse_share_type, nurse_share_value, active)
    values (btrim(p_name), coalesce(p_price, 0), p_share_type, coalesce(p_share_value, 0), coalesce(p_active, true))
    on conflict (name) do update set price = excluded.price,
      nurse_share_type = excluded.nurse_share_type,
      nurse_share_value = excluded.nurse_share_value,
      active = excluded.active
    returning id into v_id;
  else
    update public.services s
    set name = btrim(p_name), price = coalesce(p_price, 0),
        nurse_share_type = p_share_type, nurse_share_value = coalesce(p_share_value, 0),
        active = coalesce(p_active, true)
    where s.id = p_id
    returning s.id into v_id;
  end if;
  return v_id;
end; $$;
revoke all on function public.admin_upsert_service(uuid, text, numeric, text, numeric, boolean) from public;
grant execute on function public.admin_upsert_service(uuid, text, numeric, text, numeric, boolean) to authenticated;

-- مستحقات الممرضة
create or replace function public.my_earnings()
returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'total', coalesce((select sum(nurse_share_amount) from public.requests r where r.nurse_id = auth.uid() and r.status in ('completed','done')), 0),
    'paid', coalesce((select sum(nurse_share_amount) from public.requests r where r.nurse_id = auth.uid() and r.status in ('completed','done') and r.paid_nurse_at is not null), 0),
    'due', coalesce((select sum(nurse_share_amount) from public.requests r where r.nurse_id = auth.uid() and r.status in ('completed','done') and r.paid_nurse_at is null), 0),
    'visits', coalesce((
      select jsonb_agg(x) from (
        select r.id, r.service_type, r.governorate, r.markaz, r.created_at,
               r.nurse_share_amount, r.paid_nurse_at
        from public.requests r
        where r.nurse_id = auth.uid() and r.status in ('completed','done')
        order by r.created_at desc limit 50
      ) x
    ), '[]'::jsonb)
  );
$$;
revoke all on function public.my_earnings() from public;
grant execute on function public.my_earnings() to authenticated;

-- لوحة الحسابات للمشرف
create or replace function public.admin_accounts()
returns jsonb
language sql stable security definer set search_path = public as $$
  select case when not public.is_admin() then null::jsonb else jsonb_build_object(
    'today', coalesce((select sum(service_price) from public.requests r where r.status in ('completed','done') and r.created_at >= date_trunc('day', now())), 0),
    'month', coalesce((select sum(service_price) from public.requests r where r.status in ('completed','done') and r.created_at >= date_trunc('month', now())), 0),
    'all_time', coalesce((select sum(service_price) from public.requests r where r.status in ('completed','done')), 0),
    'owed_to_nurses', coalesce((select sum(nurse_share_amount) from public.requests r where r.status in ('completed','done') and r.paid_nurse_at is null), 0),
    'uncollected', coalesce((select sum(service_price) from public.requests r where r.status in ('completed','done') and r.collected_at is null), 0),
    'rows', coalesce((
      select jsonb_agg(x) from (
        select r.id, r.patient_name, r.service_type, r.governorate, r.markaz, r.nurse_name,
               r.created_at, r.service_price, r.nurse_share_amount, r.platform_share_amount,
               r.collected_at, r.paid_nurse_at
        from public.requests r
        where r.status in ('completed','done')
        order by r.created_at desc limit 300
      ) x
    ), '[]'::jsonb)
  ) end;
$$;
revoke all on function public.admin_accounts() from public;
grant execute on function public.admin_accounts() to authenticated;

insert into public.services (name, price, nurse_share_type, nurse_share_value)
select v.name, 0, 'percent', 0
from (values ('تمريض عام'), ('حقن ومحاليل'), ('غيار جروح'), ('رعاية مسنين'), ('متابعة حمل'), ('علاج طبيعي'), ('سحب عينات'), ('حضور ليلة')) as v(name)
on conflict (name) do nothing;
