-- تمريضي: جدول الطلبات المشترك بين جهاز المريض وجهاز الممرض.
-- الصق الملف ده كله في Supabase → SQL Editor → New query → Run.
-- مفيش حسابات مستخدمين في البروتوتايب، فالمفتاح العام (anon) مسموح له
-- يقرأ ويكتب في الجدول ده بس.

create table if not exists public.requests (
  id uuid primary key default gen_random_uuid(),
  patient_name text not null default '',
  phone text not null default '',
  address text not null default '',
  service_type text not null default '',
  notes text not null default '',
  status text not null default 'pending',
  nurse_name text,
  created_at timestamptz not null default now(),
  accepted_at timestamptz
);

create index if not exists requests_created_at_idx
  on public.requests (created_at desc);

alter table public.requests enable row level security;

drop policy if exists "requests anon read" on public.requests;
create policy "requests anon read"
  on public.requests for select
  to anon, authenticated
  using (true);

drop policy if exists "requests anon insert" on public.requests;
create policy "requests anon insert"
  on public.requests for insert
  to anon, authenticated
  with check (true);

drop policy if exists "requests anon update" on public.requests;
create policy "requests anon update"
  on public.requests for update
  to anon, authenticated
  using (true)
  with check (true);

grant select, insert, update on public.requests to anon, authenticated;

-- التحديث المباشر (realtime) عشان الطلبات تظهر لوحدها على جهاز الممرض.
alter publication supabase_realtime add table public.requests;
