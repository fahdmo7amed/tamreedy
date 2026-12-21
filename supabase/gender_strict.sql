-- تمريضي 1.8.3: النوع شرط حقيقي — في التوزيع وفي القبول.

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
    and (
      r.preferred_gender = 'any'
      or (me.gd is not null and r.preferred_gender = me.gd)
    )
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

-- القبول: نفس شرط النوع، عشان محدش يقبل طلب مش من حقه حتى لو نادى الدالة مباشرة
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
      r.preferred_gender = 'any'
      or r.preferred_gender = (select p.gender from public.profiles p where p.user_id = auth.uid())
    )
  returning r.*;
$$;
revoke all on function public.claim_request(uuid) from public;
grant execute on function public.claim_request(uuid) to authenticated;
