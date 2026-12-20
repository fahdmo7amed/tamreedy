-- تمريضي: تقفيل جدول الطلبات.
-- المريض (بدون حساب) يقدر يبعت طلب بس، ومش يقدر يقرأ ولا يعدل أي حاجة.
-- الممرض المسجل دخول بس هو اللي يقرأ الطلبات ويقبلها.
-- الصق الملف ده في Supabase → SQL Editor → New query → Run.

alter table public.requests enable row level security;

-- السياسات القديمة المفتوحة
drop policy if exists "requests anon read" on public.requests;
drop policy if exists "requests anon insert" on public.requests;
drop policy if exists "requests anon update" on public.requests;

-- السياسات الجديدة
drop policy if exists "requests patient insert" on public.requests;
drop policy if exists "requests nurse read" on public.requests;
drop policy if exists "requests nurse update" on public.requests;

-- المريض: إدخال بس
create policy "requests patient insert"
  on public.requests for insert
  to anon, authenticated
  with check (true);

-- الممرض: قراءة وتعديل، للمسجلين بس
create policy "requests nurse read"
  on public.requests for select
  to authenticated
  using (true);

create policy "requests nurse update"
  on public.requests for update
  to authenticated
  using (true)
  with check (true);

-- الأنون ملهوش دعوة بالتعديل خالص
revoke update on public.requests from anon;
grant select, insert, update on public.requests to authenticated;
