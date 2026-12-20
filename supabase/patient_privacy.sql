-- تمريضي 1.4: الطلب قبل ما يتاخد مفيهوش أي بيانات تعرّف المريض.

-- 1) الممرض ميقدرش يقرأ الجدول إلا للطلبات اللي هو خدها. المشرف بيقرأ الكل.
drop policy if exists "requests staff read" on public.requests;
create policy "requests staff read"
  on public.requests for select
  to authenticated
  using (
    public.staff_status() = 'approved'
    and (
      public.staff_role() = 'admin'
      or nurse_id = auth.uid()
    )
  );

-- 2) قايمة الطلبات المتاحة للممرض: محافظته والمحافظات المجاورة، من غير اسم
--    ولا تليفون ولا عنوان ولا إحداثيات. المسافة بتتحسب على السيرفر من موقع
--    الممرض اللي بيبعته وقت الطلب، والإحداثيات نفسها مش بتخرج.
create or replace function public.nurse_pending(
  p_lat double precision default null,
  p_lng double precision default null
)
returns table (
  id uuid,
  governorate text,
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
    select public.staff_governorate() as gov, public.staff_status() as st
  )
  select
    r.id,
    r.governorate,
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
    and (
      r.governorate = me.gov
      or exists (
        select 1 from public.governorate_neighbours n
        where n.governorate = me.gov and n.neighbour = r.governorate
      )
    )
  order by distance_km nulls last, r.created_at desc;
$$;

-- 3) الحجز: أول ممرض يوصل بيكسب، والتاني بيرجع فاضي.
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
  returning r.*;
$$;

revoke all on function public.nurse_pending(double precision, double precision) from public;
revoke all on function public.claim_request(uuid) from public;
grant execute on function public.nurse_pending(double precision, double precision) to authenticated;
grant execute on function public.claim_request(uuid) to authenticated;
grant all on public.requests to service_role;
