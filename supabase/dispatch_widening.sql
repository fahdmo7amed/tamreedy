-- تمريضي 1.3: توسيع التوزيع للمحافظات المجاورة بعد ١٠ دقايق.

-- 1) جدول الجيران (اتجاهين)
create table if not exists public.governorate_neighbours (
  governorate text not null,
  neighbour text not null,
  primary key (governorate, neighbour)
);

delete from public.governorate_neighbours;

insert into public.governorate_neighbours (governorate, neighbour) values
  ('القاهرة','الجيزة'), ('القاهرة','القليوبية'), ('القاهرة','الشرقية'), ('القاهرة','السويس'),
  ('الجيزة','القاهرة'), ('الجيزة','القليوبية'), ('الجيزة','بني سويف'), ('الجيزة','الفيوم'), ('الجيزة','المنيا'), ('الجيزة','مطروح'), ('الجيزة','الوادي الجديد'),
  ('الإسكندرية','البحيرة'), ('الإسكندرية','مطروح'),
  ('القليوبية','القاهرة'), ('القليوبية','الجيزة'), ('القليوبية','الشرقية'), ('القليوبية','الدقهلية'), ('القليوبية','الغربية'), ('القليوبية','المنوفية'),
  ('الشرقية','القاهرة'), ('الشرقية','القليوبية'), ('الشرقية','الدقهلية'), ('الشرقية','الغربية'), ('الشرقية','الإسماعيلية'), ('الشرقية','بورسعيد'),
  ('الدقهلية','كفر الشيخ'), ('الدقهلية','الغربية'), ('الدقهلية','الشرقية'), ('الدقهلية','دمياط'), ('الدقهلية','بورسعيد'), ('الدقهلية','القليوبية'),
  ('البحيرة','الإسكندرية'), ('البحيرة','كفر الشيخ'), ('البحيرة','الغربية'), ('البحيرة','المنوفية'), ('البحيرة','مطروح'), ('البحيرة','الجيزة'),
  ('المنوفية','الغربية'), ('المنوفية','القليوبية'), ('المنوفية','البحيرة'), ('المنوفية','الجيزة'),
  ('الغربية','كفر الشيخ'), ('الغربية','الدقهلية'), ('الغربية','المنوفية'), ('الغربية','القليوبية'), ('الغربية','الشرقية'), ('الغربية','البحيرة'),
  ('كفر الشيخ','البحيرة'), ('كفر الشيخ','الغربية'), ('كفر الشيخ','الدقهلية'), ('كفر الشيخ','دمياط'),
  ('دمياط','الدقهلية'), ('دمياط','بورسعيد'), ('دمياط','كفر الشيخ'),
  ('بورسعيد','دمياط'), ('بورسعيد','الدقهلية'), ('بورسعيد','الشرقية'), ('بورسعيد','شمال سيناء'), ('بورسعيد','الإسماعيلية'),
  ('الإسماعيلية','الشرقية'), ('الإسماعيلية','بورسعيد'), ('الإسماعيلية','السويس'), ('الإسماعيلية','شمال سيناء'), ('الإسماعيلية','القاهرة'),
  ('السويس','القاهرة'), ('السويس','الإسماعيلية'), ('السويس','جنوب سيناء'), ('السويس','البحر الأحمر'), ('السويس','الشرقية'),
  ('شمال سيناء','بورسعيد'), ('شمال سيناء','الإسماعيلية'), ('شمال سيناء','جنوب سيناء'),
  ('جنوب سيناء','السويس'), ('جنوب سيناء','شمال سيناء'), ('جنوب سيناء','البحر الأحمر'),
  ('بني سويف','الجيزة'), ('بني سويف','الفيوم'), ('بني سويف','المنيا'), ('بني سويف','القاهرة'),
  ('الفيوم','الجيزة'), ('الفيوم','بني سويف'),
  ('المنيا','بني سويف'), ('المنيا','أسيوط'), ('المنيا','الوادي الجديد'), ('المنيا','البحر الأحمر'), ('المنيا','الجيزة'),
  ('أسيوط','المنيا'), ('أسيوط','سوهاج'), ('أسيوط','الوادي الجديد'), ('أسيوط','البحر الأحمر'),
  ('سوهاج','أسيوط'), ('سوهاج','قنا'), ('سوهاج','البحر الأحمر'), ('سوهاج','الوادي الجديد'),
  ('قنا','سوهاج'), ('قنا','الأقصر'), ('قنا','البحر الأحمر'), ('قنا','الوادي الجديد'),
  ('الأقصر','قنا'), ('الأقصر','أسوان'), ('الأقصر','البحر الأحمر'), ('الأقصر','الوادي الجديد'),
  ('أسوان','الأقصر'), ('أسوان','البحر الأحمر'), ('أسوان','الوادي الجديد'),
  ('البحر الأحمر','السويس'), ('البحر الأحمر','جنوب سيناء'), ('البحر الأحمر','أسيوط'), ('البحر الأحمر','سوهاج'),
  ('البحر الأحمر','قنا'), ('البحر الأحمر','الأقصر'), ('البحر الأحمر','أسوان'), ('البحر الأحمر','المنيا'), ('البحر الأحمر','الوادي الجديد'),
  ('الوادي الجديد','المنيا'), ('الوادي الجديد','أسيوط'), ('الوادي الجديد','سوهاج'), ('الوادي الجديد','قنا'),
  ('الوادي الجديد','الأقصر'), ('الوادي الجديد','أسوان'), ('الوادي الجديد','البحر الأحمر'), ('الوادي الجديد','مطروح'), ('الوادي الجديد','الجيزة'),
  ('مطروح','الإسكندرية'), ('مطروح','البحيرة'), ('مطروح','الجيزة'), ('مطروح','الوادي الجديد');

alter table public.governorate_neighbours enable row level security;
drop policy if exists "neighbours read" on public.governorate_neighbours;
create policy "neighbours read" on public.governorate_neighbours for select to anon, authenticated using (true);
grant select on public.governorate_neighbours to anon, authenticated;

-- 2) opens_at على الطلب: لما يعدي ١٠ دقايق يفتح لممرضي المحافظات المجاورة
alter table public.requests add column if not exists opens_at timestamptz;
update public.requests set opens_at = created_at + interval '10 minutes' where opens_at is null;
alter table public.requests alter column opens_at set default (now() + interval '10 minutes');

-- 3) سياسات القراءة والقبول مع التوسيع
drop policy if exists "requests staff read" on public.requests;
drop policy if exists "requests staff update" on public.requests;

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
          or (
            opens_at <= now()
            and exists (
              select 1 from public.governorate_neighbours n
              where n.governorate = public.staff_governorate()
                and n.neighbour = public.requests.governorate
            )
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
          or (
            opens_at <= now()
            and exists (
              select 1 from public.governorate_neighbours n
              where n.governorate = public.staff_governorate()
                and n.neighbour = public.requests.governorate
            )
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
