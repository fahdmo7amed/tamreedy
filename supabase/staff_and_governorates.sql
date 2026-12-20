-- تمريضي 1.3: حسابات الطاقم بموافقة المشرف + المحافظات + القبول كحجز.
-- الصق الملف ده كله في Supabase → SQL Editor → New query → Run.

-- 1) الأعمدة الجديدة
do $$
begin
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'profiles' and column_name = 'id'
  ) then
    alter table public.profiles rename column id to user_id;
  end if;
end $$;

alter table public.profiles add column if not exists status text not null default 'pending';
alter table public.profiles add column if not exists full_name text;
alter table public.profiles add column if not exists phone text;
alter table public.profiles add column if not exists governorate text;

alter table public.profiles drop constraint if exists profiles_status_check;
alter table public.profiles add constraint profiles_status_check
  check (status in ('pending', 'approved', 'rejected'));

alter table public.requests add column if not exists governorate text not null default '';
alter table public.requests add column if not exists nurse_id uuid;

create index if not exists requests_governorate_idx on public.requests (governorate);

-- 2) حساب المشرف (صاحب التطبيق)
insert into public.profiles (user_id, email, role, status, full_name)
select id, email, 'admin', 'approved', 'فهد محمد'
from auth.users where email = 'mohammedsalimfahad12@gmail.com'
on conflict (user_id) do update
  set role = 'admin', status = 'approved', email = excluded.email;

-- 3) دوال مساعدة (security definer عشان السياسات ما تلفش على نفسها)
create or replace function public.staff_role()
returns text language sql stable security definer set search_path = public as $$
  select coalesce((select role from public.profiles where user_id = auth.uid()), '');
$$;

create or replace function public.staff_status()
returns text language sql stable security definer set search_path = public as $$
  select coalesce((select status from public.profiles where user_id = auth.uid()), '');
$$;

create or replace function public.staff_governorate()
returns text language sql stable security definer set search_path = public as $$
  select coalesce((select governorate from public.profiles where user_id = auth.uid()), '');
$$;

grant execute on function public.staff_role(), public.staff_status(), public.staff_governorate() to anon, authenticated;

-- 4) سياسات الطلبات
alter table public.requests enable row level security;

drop policy if exists "requests patient insert" on public.requests;
drop policy if exists "requests staff read" on public.requests;
drop policy if exists "requests staff update" on public.requests;
drop policy if exists "requests nurse read" on public.requests;
drop policy if exists "requests nurse update" on public.requests;

-- المريض (بدون حساب): إدخال بس
create policy "requests patient insert"
  on public.requests for insert
  to anon, authenticated
  with check (true);

-- الطاقم المعتمد: المشرف يشوف الكل، الممرض يشوف محافظته،
-- وبعد ما ياخد الطلب بيشوفه هو بس (بيختفي من قايمة الباقي).
create policy "requests staff read"
  on public.requests for select
  to authenticated
  using (
    public.staff_status() = 'approved'
    and (
      public.staff_role() = 'admin'
      or (
        governorate = public.staff_governorate()
        and (status = 'pending' or nurse_id = auth.uid())
      )
    )
  );

-- القبول = حجز: التعديل للطلبات اللي لسه pending في محافظته بس،
-- والشرط ده هو اللي بيخلي أول ممرض هو الوحيد اللي ينجح.
create policy "requests staff update"
  on public.requests for update
  to authenticated
  using (
    public.staff_status() = 'approved'
    and (
      public.staff_role() = 'admin'
      or (governorate = public.staff_governorate() and status = 'pending')
    )
  )
  with check (
    public.staff_status() = 'approved'
    and (
      public.staff_role() = 'admin'
      or (governorate = public.staff_governorate() and nurse_id = auth.uid())
    )
  );

-- 5) سياسات البروفايلات
alter table public.profiles enable row level security;

drop policy if exists "profiles self read" on public.profiles;
drop policy if exists "profiles self insert" on public.profiles;
drop policy if exists "profiles admin update" on public.profiles;
drop policy if exists "profiles staff read own" on public.profiles;

create policy "profiles staff read own"
  on public.profiles for select
  to authenticated
  using (user_id = auth.uid() or public.staff_role() = 'admin');

create policy "profiles self insert"
  on public.profiles for insert
  to authenticated
  with check (user_id = auth.uid() and role = 'nurse' and status = 'pending');

create policy "profiles admin update"
  on public.profiles for update
  to authenticated
  using (public.staff_role() = 'admin')
  with check (public.staff_role() = 'admin');

grant select, insert, update on public.profiles to authenticated;
revoke update on public.requests from anon;
revoke insert, update, delete on public.profiles from anon;
