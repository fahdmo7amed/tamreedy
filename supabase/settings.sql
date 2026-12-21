-- تمريضي 1.9.0: لوحة تحكم كاملة — كل حاجة تتفتح وتتقفل من غير بناء جديد.

create table if not exists public.app_settings (
  key text primary key,
  value jsonb not null default 'true'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.app_settings enable row level security;
drop policy if exists "settings admin read" on public.app_settings;
create policy "settings admin read" on public.app_settings for select to authenticated using (public.is_admin());
grant select on public.app_settings to authenticated;
grant all on public.app_settings to service_role;

insert into public.app_settings (key, value) values
  ('section_nursing', 'true'::jsonb),
  ('section_lab', 'true'::jsonb),
  ('section_elderly', 'true'::jsonb),
  ('section_products', 'true'::jsonb),
  ('feature_rating', 'true'::jsonb),
  ('feature_gender', 'true'::jsonb),
  ('feature_payments', 'true'::jsonb),
  ('pay_cash', 'true'::jsonb),
  ('pay_wallet', 'true'::jsonb),
  ('pay_instapay', 'true'::jsonb),
  ('pay_visa', 'true'::jsonb),
  ('feature_map', 'true'::jsonb),
  ('feature_supplies', 'true'::jsonb),
  ('feature_nurse_signup', 'true'::jsonb),
  ('maintenance', 'false'::jsonb)
on conflict (key) do nothing;

-- قراءة الإعدادات للتطبيق (من غير ما تكشف أي حاجة حساسة)
create or replace function public.app_settings_public()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(jsonb_object_agg(s.key, s.value), '{}'::jsonb) from public.app_settings s;
$$;
revoke all on function public.app_settings_public() from public;
grant execute on function public.app_settings_public() to anon, authenticated;

create or replace function public.admin_set_setting(p_key text, p_value jsonb)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    return false;
  end if;
  insert into public.app_settings (key, value, updated_at)
  values (p_key, p_value, now())
  on conflict (key) do update set value = excluded.value, updated_at = now();
  return true;
end;
$$;
revoke all on function public.admin_set_setting(text, jsonb) from public;
grant execute on function public.admin_set_setting(text, jsonb) to authenticated;

-- دالة مساعدة داخلية
create or replace function public.setting_on(p_key text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce((select (s.value)::text::boolean from public.app_settings s where s.key = p_key), true);
$$;

-- ١) منع أي طلب وقت الصيانة أو لقسم مقفول أو طريقة دفع مقفولة
create or replace function public.requests_guard()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_section text;
begin
  if public.setting_on('maintenance') then
    raise exception 'الخدمة متوقفة مؤقتًا' using errcode = 'P0001';
  end if;

  select coalesce(sv.section, 'nursing_general') into v_section
  from public.services sv where sv.name = new.service_type limit 1;

  if v_section = 'lab' and not public.setting_on('section_lab') then
    raise exception 'قسم التحاليل مقفول حاليًا' using errcode = 'P0001';
  end if;
  if v_section = 'elderly' and not public.setting_on('section_elderly') then
    raise exception 'قسم رعاية كبار السن مقفول حاليًا' using errcode = 'P0001';
  end if;
  if v_section = 'nursing_general' and not public.setting_on('section_nursing') then
    raise exception 'قسم التمريض العام مقفول حاليًا' using errcode = 'P0001';
  end if;

  if new.payment_method is not null then
    if not public.setting_on('feature_payments') then
      raise exception 'الدفع الإلكتروني مقفول حاليًا' using errcode = 'P0001';
    end if;
    if new.payment_method = 'wallet' and not public.setting_on('pay_wallet') then
      raise exception 'المحفظة مقفولة حاليًا' using errcode = 'P0001';
    end if;
    if new.payment_method = 'instapay' and not public.setting_on('pay_instapay') then
      raise exception 'إنستا باي مقفول حاليًا' using errcode = 'P0001';
    end if;
    if new.payment_method = 'visa' and not public.setting_on('pay_visa') then
      raise exception 'الفيزا مقفولة حاليًا' using errcode = 'P0001';
    end if;
    if new.payment_method = 'cash' and not public.setting_on('pay_cash') then
      raise exception 'الدفع كاش مقفول حاليًا' using errcode = 'P0001';
    end if;
  end if;
  return new;
end;
$$;
drop trigger if exists requests_guard on public.requests;
create trigger requests_guard before insert on public.requests
  for each row execute function public.requests_guard();

-- ٢) منع بنود المستلزمات لو الخاصية مقفولة
create or replace function public.items_guard()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.setting_on('feature_supplies') then
    raise exception 'المستلزمات مقفولة حاليًا' using errcode = 'P0001';
  end if;
  return new;
end;
$$;
drop trigger if exists items_guard on public.request_items;
create trigger items_guard before insert on public.request_items
  for each row execute function public.items_guard();

-- ٣) تسجيل ممرضين جداد لو الباب مقفول
create or replace function public.profiles_guard()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.role = 'nurse' and not public.setting_on('feature_nurse_signup') then
    raise exception 'تسجيل الممرضين متوقف حاليًا' using errcode = 'P0001';
  end if;
  return new;
end;
$$;
drop trigger if exists profiles_guard on public.profiles;
create trigger profiles_guard before insert on public.profiles
  for each row execute function public.profiles_guard();

-- ٤) التقييم حسب الخاصية
create or replace function public.rate_request(p_id uuid, p_rating int, p_note text default null)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.setting_on('feature_rating') then
    return false;
  end if;
  if p_rating is null or p_rating < 1 or p_rating > 5 then
    return false;
  end if;
  update public.requests r
  set rating = p_rating,
      rating_note = nullif(btrim(coalesce(p_note, '')), ''),
      rated_at = now()
  where r.id = p_id and r.status in ('completed', 'done') and r.rating is null;
  return found;
end;
$$;

-- ٥) المستلزمات الحرة حسب الخاصية
create or replace function public.nurse_set_supplies(p_id uuid, p_note text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.setting_on('feature_supplies') then
    return false;
  end if;
  update public.requests r
  set supplies_note = nullif(btrim(coalesce(p_note, '')), ''),
      updated_at = now()
  where r.id = p_id
    and r.nurse_id = auth.uid()
    and r.status in ('accepted', 'completed', 'done');
  return found;
end;
$$;

-- ٦) تفضيل النوع يتجاهل لو الخاصية مقفولة
create or replace function public.nurse_pending(
  p_lat double precision default null,
  p_lng double precision default null,
  p_wide boolean default false
)
returns table (
  id uuid, governorate text, markaz text, service_type text,
  created_at timestamptz, has_location boolean, distance_km double precision
)
language sql
stable
security definer
set search_path = public
as $$
  with me as (
    select public.staff_governorate() as gov,
           public.staff_status() as st,
           (select p.markaz from public.profiles p where p.user_id = auth.uid()) as mz,
           (select p.gender from public.profiles p where p.user_id = auth.uid()) as gd,
           public.setting_on('feature_gender') as gender_on
  )
  select r.id, r.governorate, r.markaz, r.service_type, r.created_at,
    (r.lat is not null and r.lng is not null) as has_location,
    case
      when p_lat is not null and p_lng is not null and r.lat is not null and r.lng is not null then
        6371 * 2 * asin(sqrt(
          power(sin(radians(r.lat - p_lat) / 2), 2) +
          cos(radians(p_lat)) * cos(radians(r.lat)) * power(sin(radians(r.lng - p_lng) / 2), 2)
        ))
      else null
    end as distance_km
  from public.requests r cross join me
  where me.st = 'approved'
    and r.status = 'pending'
    and (
      not me.gender_on
      or r.preferred_gender = 'any'
      or (me.gd is not null and r.preferred_gender = me.gd)
    )
    and (
      case
        when p_wide then
          r.governorate = me.gov
          or exists (select 1 from public.governorate_neighbours n where n.governorate = me.gov and n.neighbour = r.governorate)
        else r.markaz is not null and r.markaz = me.mz
      end
    )
  order by distance_km nulls last, r.created_at desc;
$$;
revoke all on function public.nurse_pending(double precision, double precision, boolean) from public;
grant execute on function public.nurse_pending(double precision, double precision, boolean) to authenticated;

create or replace function public.claim_request(p_id uuid)
returns setof public.requests
language sql
security definer
set search_path = public
as $$
  update public.requests r
  set status = 'accepted',
      nurse_id = auth.uid(),
      nurse_name = coalesce((select p.full_name from public.profiles p where p.user_id = auth.uid()), 'ممرض'),
      accepted_at = now()
  where r.id = p_id
    and r.status = 'pending'
    and public.staff_status() = 'approved'
    and (
      not public.setting_on('feature_gender')
      or r.preferred_gender = 'any'
      or r.preferred_gender = (select p.gender from public.profiles p where p.user_id = auth.uid())
    )
  returning r.*;
$$;
revoke all on function public.claim_request(uuid) from public;
grant execute on function public.claim_request(uuid) to authenticated;
