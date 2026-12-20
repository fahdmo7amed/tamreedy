-- تمريضي 1.3: إحداثيات الطلب + إلغاء شرط الـ١٠ دقايق (الترتيب بالمسافة في التطبيق).

alter table public.requests add column if not exists lat double precision;
alter table public.requests add column if not exists lng double precision;

drop policy if exists "requests staff read" on public.requests;
drop policy if exists "requests staff update" on public.requests;

-- الممرض المعتمد يشوف طلبات محافظته والمحافظات المجاورة فورًا (الترتيب بالمسافة في التطبيق)
create policy "requests staff read"
  on public.requests for select
  to authenticated
  using (
    public.staff_status() = 'approved'
    and (
      public.staff_role() = 'admin'
      or nurse_id = auth.uid()
      or (
        status = 'pending'
        and (
          governorate = public.staff_governorate()
          or exists (
            select 1 from public.governorate_neighbours n
            where n.governorate = public.staff_governorate()
              and n.neighbour = public.requests.governorate
          )
        )
      )
    )
  );

create policy "requests staff update"
  on public.requests for update
  to authenticated
  using (
    public.staff_status() = 'approved'
    and (
      public.staff_role() = 'admin'
      or (
        status = 'pending'
        and (
          governorate = public.staff_governorate()
          or exists (
            select 1 from public.governorate_neighbours n
            where n.governorate = public.staff_governorate()
              and n.neighbour = public.requests.governorate
          )
        )
      )
    )
  )
  with check (
    public.staff_status() = 'approved'
    and (
      public.staff_role() = 'admin'
      or nurse_id = auth.uid()
    )
  );
