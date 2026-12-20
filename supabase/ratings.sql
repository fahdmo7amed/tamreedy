-- تمريضي 1.5.1: صورة شخصية للممرض + تقييم الزيارة من جهاز المريض.

alter table public.profiles add column if not exists avatar_path text;
alter table public.requests add column if not exists rating int;
alter table public.requests add column if not exists rating_note text;
alter table public.requests add column if not exists rated_at timestamptz;

-- الممرض ميقدرش يكتب في جدول الطلبات مباشرة (الحجز والإنهاء بيمروا على دوال)
revoke update on public.requests from authenticated;
revoke update on public.requests from anon;

create or replace function public.set_my_ids(
  p_id_card text default null,
  p_national_id text default null,
  p_avatar text default null
)
returns void
language sql
security definer
set search_path = public
as $$
  update public.profiles
  set id_card_path = coalesce(p_id_card, id_card_path),
      national_id_path = coalesce(p_national_id, national_id_path),
      avatar_path = coalesce(p_avatar, avatar_path)
  where user_id = auth.uid();
$$;
revoke all on function public.set_my_ids(text, text, text) from public;
grant execute on function public.set_my_ids(text, text, text) to authenticated;
drop function if exists public.set_my_ids(text, text);

-- الممرض (أو المشرف) بينهي الزيارة
create or replace function public.complete_request(p_id uuid)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.requests r
  set status = 'completed'
  where r.id = p_id
    and r.status = 'accepted'
    and public.staff_status() = 'approved'
    and (r.nurse_id = auth.uid() or public.is_admin());
  return found;
end;
$$;
revoke all on function public.complete_request(uuid) from public;
grant execute on function public.complete_request(uuid) to authenticated;

-- المريض (من غير حساب) بيقرا حالة طلبه بالـ id اللي عنده بس
create or replace function public.request_status(p_id uuid)
returns table (status text, rating int)
language sql
security definer
set search_path = public
as $$
  select r.status, r.rating from public.requests r where r.id = p_id;
$$;
revoke all on function public.request_status(uuid) from public;
grant execute on function public.request_status(uuid) to anon, authenticated;

-- التقييم: مرة واحدة، وبعد ما الزيارة تخلص بس
create or replace function public.rate_request(p_id uuid, p_rating int, p_note text default null)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_rating is null or p_rating < 1 or p_rating > 5 then
    return false;
  end if;
  update public.requests r
  set rating = p_rating,
      rating_note = nullif(btrim(coalesce(p_note, '')), ''),
      rated_at = now()
  where r.id = p_id
    and r.status in ('completed', 'done')
    and r.rating is null;
  return found;
end;
$$;
revoke all on function public.rate_request(uuid, int, text) from public;
grant execute on function public.rate_request(uuid, int, text) to anon, authenticated;

-- متوسط التقييم لكل ممرض (المشرف بيشوف الكل، الممرض بيشوف نفسه)
create or replace function public.nurse_ratings()
returns table (user_id uuid, avg_rating numeric, ratings_count int)
language sql
security definer
set search_path = public
as $$
  select p.user_id,
         round(avg(r.rating)::numeric, 1) as avg_rating,
         count(r.rating)::int as ratings_count
  from public.profiles p
  left join public.requests r
    on r.nurse_id = p.user_id and r.rating is not null
  where p.role = 'nurse'
    and (public.is_admin() or p.user_id = auth.uid())
  group by p.user_id;
$$;
revoke all on function public.nurse_ratings() from public;
grant execute on function public.nurse_ratings() to authenticated;

-- آخر التقييمات بملاحظاتها (للمشرف أو للممرض نفسه)
create or replace function public.nurse_recent_ratings(p_user_id uuid)
returns table (rating int, rating_note text, rated_at timestamptz, service_type text, governorate text)
language sql
security definer
set search_path = public
as $$
  select r.rating, r.rating_note, r.rated_at, r.service_type, r.governorate
  from public.requests r
  where r.nurse_id = p_user_id
    and r.rating is not null
    and (public.is_admin() or p_user_id = auth.uid())
  order by r.rated_at desc
  limit 30;
$$;
revoke all on function public.nurse_recent_ratings(uuid) from public;
grant execute on function public.nurse_recent_ratings(uuid) to authenticated;

grant all on public.requests to service_role;
grant all on public.profiles to service_role;


create or replace function public.rate_request(p_id uuid, p_rating int, p_note text default null)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_rating is null or p_rating < 1 or p_rating > 5 then
    return false;
  end if;
  -- الموظفين (الممرض والمشرف) مايقدروش يقيّموا
  if auth.uid() is not null and (public.staff_status() = 'approved') then
    return false;
  end if;
  update public.requests r
  set rating = p_rating,
      rating_note = nullif(btrim(coalesce(p_note, '')), ''),
      rated_at = now()
  where r.id = p_id
    and r.status in ('completed', 'done')
    and r.rating is null;
  return found;
end;
$$;
revoke all on function public.rate_request(uuid, int, text) from public;
grant execute on function public.rate_request(uuid, int, text) to anon, authenticated;
