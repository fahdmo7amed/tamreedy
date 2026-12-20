-- تمريضي 1.6: لوحة تحكم المشرف — كل الأرقام في نداء واحد.
create or replace function public.admin_dashboard()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select case
    when not public.is_admin() then null::jsonb
    else jsonb_build_object(
      'today_total', (select count(*) from public.requests r where r.created_at >= date_trunc('day', now())),
      'open_pending', (select count(*) from public.requests r where r.status = 'pending'),
      'accepted', (select count(*) from public.requests r where r.status = 'accepted'),
      'completed', (select count(*) from public.requests r where r.status in ('completed', 'done')),
      'avg_rating', (select round(avg(r.rating)::numeric, 1) from public.requests r where r.rating is not null),
      'ratings_count', (select count(*) from public.requests r where r.rating is not null),
      'nurses_approved', (select count(*) from public.profiles p where p.role = 'nurse' and p.status = 'approved'),
      'nurses_pending', (select count(*) from public.profiles p where p.role = 'nurse' and p.status = 'pending'),
      'recent', (
        select coalesce(jsonb_agg(x), '[]'::jsonb) from (
          select r.id, r.patient_name, r.governorate, r.markaz, r.service_type, r.status, r.created_at
          from public.requests r order by r.created_at desc limit 5
        ) x
      ),
      'by_governorate', (
        select coalesce(jsonb_agg(g), '[]'::jsonb) from (
          select r.governorate, count(*)::int as c
          from public.requests r
          where r.created_at >= date_trunc('day', now())
          group by r.governorate order by c desc limit 5
        ) g
      )
    )
  end;
$$;
revoke all on function public.admin_dashboard() from public;
grant execute on function public.admin_dashboard() to authenticated;
