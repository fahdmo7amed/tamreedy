-- تمريضي 1.10.0: دور «خدمة العملاء» (support).
-- خدمة العملاء: بتشوف كل الطلبات ببيانات التواصل، بتضيف ملاحظة متابعة،
-- وبتعلّم المتابعة خلصت. مفيش أسعار ولا كتالوج ولا حسابات ولا ممرضين ولا إعدادات،
-- ومش بتستلم زيارة ولا بتخلصها.
-- الصق الملف ده كله في Supabase → SQL Editor → New query → Run.

-- ١) الدور الجديد في البروفايلات
alter table public.profiles drop constraint if exists profiles_role_check;
alter table public.profiles add constraint profiles_role_check
  check (role in ('admin', 'nurse', 'support'));

-- ٢) هل اللي بيسأل حساب خدمة عملاء معتمد؟
create or replace function public.is_support()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles p
    where p.user_id = auth.uid() and p.role = 'support' and p.status = 'approved'
  );
$$;
revoke all on function public.is_support() from public;
grant execute on function public.is_support() to authenticated;

-- ٣) الطلبات: خدمة العملاء بتقرأ الكل، وبس تقرأ
drop policy if exists "requests staff read" on public.requests;
create policy "requests staff read"
  on public.requests for select
  to authenticated
  using (
    public.staff_status() = 'approved'
    and (
      public.staff_role() = 'admin'
      or public.is_support()
      or nurse_id = auth.uid()
    )
  );

-- التعديل على الطلبات يفضل للمشرف والممرض اللي خد الطلب بس
drop policy if exists "requests staff update" on public.requests;
create policy "requests staff update"
  on public.requests for update
  to authenticated
  using (
    public.staff_status() = 'approved'
    and public.staff_role() is distinct from 'support'
    and (
      public.staff_role() = 'admin'
      or (
        status = 'pending'
        and (
          governorate = public.staff_governorate()
          or exists (
            select 1 from public.governorate_neighbours n
            where n.governorate = public.staff_governorate()
              and n.neighbour = requests.governorate
          )
        )
      )
    )
  )
  with check (
    public.staff_status() = 'approved'
    and public.staff_role() is distinct from 'support'
    and (public.staff_role() = 'admin' or nurse_id = auth.uid())
  );

-- ٤) ملاحظات المتابعة: سجل لكل طلب
create table if not exists public.request_followups (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests(id) on delete cascade,
  note text not null default '',
  created_by uuid,
  created_at timestamptz not null default now(),
  done_at timestamptz,
  done_by uuid
);
create index if not exists request_followups_request_idx
  on public.request_followups (request_id, created_at desc);
alter table public.request_followups enable row level security;
revoke all on public.request_followups from anon, authenticated;
grant all on public.request_followups to service_role;

-- ٥) قايمة الطلبات لخدمة العملاء: بيانات التواصل + آخر متابعة
create or replace function public.support_requests(
  p_status text default null,
  p_limit integer default 300
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v jsonb;
begin
  if not (public.is_admin() or public.is_support()) then
    return null;
  end if;
  select coalesce(jsonb_agg(x order by x.created_at desc), '[]'::jsonb) into v
  from (
    select r.id, r.patient_name, r.phone, r.address, r.governorate, r.markaz, r.place_name,
           r.service_type, r.status, r.nurse_name, r.created_at, r.accepted_at, r.notes,
           r.payment_method, r.preferred_gender, r.service_price, r.items_total, r.total_amount,
           (select p.phone from public.profiles p where p.user_id = r.nurse_id) as nurse_phone,
           f.id as followup_id, f.note as followup_note,
           f.created_at as followup_at, f.done_at as followup_done_at
    from public.requests r
    left join lateral (
      select ff.id, ff.note, ff.created_at, ff.done_at
      from public.request_followups ff
      where ff.request_id = r.id
      order by ff.created_at desc
      limit 1
    ) f on true
    where p_status is null or p_status = '' or r.status = p_status
    order by r.created_at desc
    limit greatest(coalesce(p_limit, 300), 1)
  ) x;
  return v;
end;
$$;
revoke all on function public.support_requests(text, integer) from public;
grant execute on function public.support_requests(text, integer) to authenticated;

-- ٦) إضافة ملاحظة متابعة على طلب
create or replace function public.support_add_note(p_id uuid, p_note text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id uuid;
begin
  if not (public.is_admin() or public.is_support()) then
    return null;
  end if;
  if p_note is null or btrim(p_note) = '' then
    return null;
  end if;
  if not exists (select 1 from public.requests r where r.id = p_id) then
    return null;
  end if;
  insert into public.request_followups (request_id, note, created_by)
  values (p_id, btrim(p_note), auth.uid())
  returning id into v_id;
  return v_id;
end;
$$;
revoke all on function public.support_add_note(uuid, text) from public;
grant execute on function public.support_add_note(uuid, text) to authenticated;

-- ٧) تعليم المتابعة خلصت (أو رجوعها)
create or replace function public.support_set_followup(p_id uuid, p_done boolean)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id uuid;
begin
  if not (public.is_admin() or public.is_support()) then
    return false;
  end if;
  select ff.id into v_id
  from public.request_followups ff
  where ff.request_id = p_id
  order by ff.created_at desc
  limit 1;
  if v_id is null then
    return false;
  end if;
  update public.request_followups ff
  set done_at = case when coalesce(p_done, true) then coalesce(ff.done_at, now()) else null end,
      done_by = case when coalesce(p_done, true) then auth.uid() else null end
  where ff.id = v_id;
  return true;
end;
$$;
revoke all on function public.support_set_followup(uuid, boolean) from public;
grant execute on function public.support_set_followup(uuid, boolean) to authenticated;

-- ٨) خدمة العملاء مش ممرضين: مفيش استلام زيارة ولا قايمة طلبات للممرض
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
    and public.staff_role() in ('nurse', 'admin')
    and (
      not public.setting_on('feature_gender')
      or r.preferred_gender = 'any'
      or r.preferred_gender = (select p.gender from public.profiles p where p.user_id = auth.uid())
    )
  returning r.*;
$$;
revoke all on function public.claim_request(uuid) from public;
grant execute on function public.claim_request(uuid) to authenticated;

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
           public.staff_role() as rl,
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
    and me.rl in ('nurse', 'admin')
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

-- ٩) المشرف يقدر يوقف/يمسح خدمة العملاء زي الممرضين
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
  where p.user_id = p_user_id and p.role in ('nurse', 'support');
  return found;
end;
$$;
revoke all on function public.set_nurse_status(uuid, text) from public;
grant execute on function public.set_nurse_status(uuid, text) to authenticated;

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
  delete from public.profiles p where p.user_id = p_user_id and p.role in ('nurse', 'support');
  return found;
end;
$$;
revoke all on function public.delete_nurse(uuid) from public;
grant execute on function public.delete_nurse(uuid) to authenticated;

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
  where p.user_id = p_user_id and p.role in ('nurse', 'support');
  return found;
end;
$$;
revoke all on function public.admin_update_nurse(uuid, text, text, text, text, text, text) from public;
grant execute on function public.admin_update_nurse(uuid, text, text, text, text, text, text) to authenticated;

-- ١٠) السيرة الذاتية (CV): نفس فولدر الصور الخاص ونفس القواعد
alter table public.profiles add column if not exists cv_path text;

create or replace function public.set_my_ids(
  p_id_card text default null,
  p_national_id text default null,
  p_avatar text default null,
  p_cv text default null
)
returns void
language sql
security definer
set search_path = public
as $$
  update public.profiles
  set id_card_path = coalesce(p_id_card, id_card_path),
      national_id_path = coalesce(p_national_id, national_id_path),
      avatar_path = coalesce(p_avatar, avatar_path),
      cv_path = coalesce(p_cv, cv_path)
  where user_id = auth.uid();
$$;
drop function if exists public.set_my_ids(text, text, text);
revoke all on function public.set_my_ids(text, text, text, text) from public;
grant execute on function public.set_my_ids(text, text, text, text) to authenticated;

-- ١١) التقديم على خدمة العملاء: الحساب بيتعمل «منتظر» لحد موافقة المشرف
drop policy if exists "profiles self insert" on public.profiles;
create policy "profiles self insert"
  on public.profiles for insert
  to authenticated
  with check (
    user_id = auth.uid()
    and role in ('nurse', 'support')
    and status = 'pending'
  );
