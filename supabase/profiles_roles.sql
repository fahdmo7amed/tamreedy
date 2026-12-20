-- تمريضي: حسابات الطاقم وأدوارهم.
-- المشرف (admin) والممرض (nurse) بس هما اللي بيقروا الطلبات ويقبلوها.
-- المريض ملوش حساب خالص.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  role text not null default 'nurse' check (role in ('admin', 'nurse')),
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

drop policy if exists "profiles self read" on public.profiles;
create policy "profiles self read"
  on public.profiles for select
  to authenticated
  using (id = auth.uid());

grant select on public.profiles to authenticated;

-- حساب المشرف (صاحب التطبيق)
insert into public.profiles (id, email, role)
select id, email, 'admin' from auth.users
where email = 'mohammedsalimfahad12@gmail.com'
on conflict (id) do update set role = 'admin', email = excluded.email;

-- الطلبات: القراءة والقبول لازم يكون ليهم بروفايل
drop policy if exists "requests nurse read" on public.requests;
drop policy if exists "requests nurse update" on public.requests;
drop policy if exists "requests staff read" on public.requests;
drop policy if exists "requests staff update" on public.requests;

create policy "requests staff read"
  on public.requests for select
  to authenticated
  using (exists (select 1 from public.profiles p where p.id = auth.uid()));

create policy "requests staff update"
  on public.requests for update
  to authenticated
  using (exists (select 1 from public.profiles p where p.id = auth.uid()))
  with check (exists (select 1 from public.profiles p where p.id = auth.uid()));
