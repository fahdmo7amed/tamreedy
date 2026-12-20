-- تمريضي 1.5: صور الكارنيه والبطاقة للممرضين، في مخزن خاص.

insert into storage.buckets (id, name, public)
values ('nurse-ids', 'nurse-ids', false)
on conflict (id) do update set public = false;

alter table public.profiles add column if not exists id_card_path text;
alter table public.profiles add column if not exists national_id_path text;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles p
    where p.user_id = auth.uid() and p.role = 'admin' and p.status = 'approved'
  );
$$;

-- الممرض يكتب في فولدره هو بس
drop policy if exists "nurse ids owner insert" on storage.objects;
create policy "nurse ids owner insert"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'nurse-ids' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "nurse ids owner update" on storage.objects;
create policy "nurse ids owner update"
  on storage.objects for update to authenticated
  using (bucket_id = 'nurse-ids' and (storage.foldername(name))[1] = auth.uid()::text);

-- القراءة: صاحب الملف أو المشرف
drop policy if exists "nurse ids read" on storage.objects;
create policy "nurse ids read"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'nurse-ids'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())
  );

-- الممرض بيسجل مسار الصور بتاعته بس، من غير ما يقدر يغير حالته
create or replace function public.set_my_ids(p_id_card text default null, p_national_id text default null)
returns void
language sql
security definer
set search_path = public
as $$
  update public.profiles
  set id_card_path = coalesce(p_id_card, id_card_path),
      national_id_path = coalesce(p_national_id, national_id_path)
  where user_id = auth.uid();
$$;

revoke all on function public.set_my_ids(text, text) from public;
grant execute on function public.set_my_ids(text, text) to authenticated;
