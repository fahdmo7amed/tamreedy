-- تمريضي 1.8: كتالوج أدوية ومستلزمات + بنود الطلب + إجمالي الفاتورة.

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  category text not null default 'مستلزمات',
  price numeric not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now()
);
alter table public.products enable row level security;
drop policy if exists "products read" on public.products;
create policy "products read" on public.products for select to anon, authenticated using (true);
grant select on public.products to anon, authenticated;
grant all on public.products to service_role;

create table if not exists public.request_items (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests(id) on delete cascade,
  product_id uuid,
  name text not null,
  unit_price numeric not null default 0,
  quantity integer not null default 1 check (quantity > 0 and quantity <= 99),
  line_total numeric generated always as (unit_price * quantity) stored,
  created_at timestamptz not null default now()
);
alter table public.request_items enable row level security;
drop policy if exists "items insert" on public.request_items;
create policy "items insert" on public.request_items for insert to anon, authenticated with check (true);
drop policy if exists "items read" on public.request_items;
create policy "items read" on public.request_items for select to authenticated using (true);
drop policy if exists "items admin delete" on public.request_items;
create policy "items admin delete" on public.request_items for delete to authenticated using (public.is_admin());
grant select, insert on public.request_items to anon, authenticated;
grant delete on public.request_items to authenticated;
grant all on public.request_items to service_role;

alter table public.requests add column if not exists items_total numeric not null default 0;
alter table public.requests add column if not exists total_amount numeric;

-- إعادة حساب الإجمالي: خدمة + مستلزمات
create or replace function public.recalc_request_totals()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id uuid;
begin
  v_id := coalesce(new.request_id, old.request_id);
  update public.requests r
  set items_total = coalesce((select sum(i.line_total) from public.request_items i where i.request_id = v_id), 0),
      total_amount = coalesce(r.service_price, 0)
        + coalesce((select sum(i.line_total) from public.request_items i where i.request_id = v_id), 0)
  where r.id = v_id;
  return null;
end;
$$;
drop trigger if exists request_items_totals on public.request_items;
create trigger request_items_totals after insert or update or delete on public.request_items
  for each row execute function public.recalc_request_totals();

-- لما السعر يتقفل عند إتمام الزيارة، الإجمالي يتحدث
create or replace function public.recalc_on_service_price()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  new.total_amount := coalesce(new.service_price, 0) + coalesce(new.items_total, 0);
  return new;
end;
$$;
drop trigger if exists requests_totals on public.requests;
create trigger requests_totals before update of service_price, items_total on public.requests
  for each row execute function public.recalc_on_service_price();

-- المريض يشوف بنود طلبه
create or replace function public.request_items_list(p_id uuid)
returns table (name text, unit_price numeric, quantity integer, line_total numeric)
language sql
stable
security definer
set search_path = public
as $$
  select i.name, i.unit_price, i.quantity, i.line_total
  from public.request_items i
  where i.request_id = p_id
  order by i.created_at;
$$;
revoke all on function public.request_items_list(uuid) from public;
grant execute on function public.request_items_list(uuid) to anon, authenticated;

-- المشرف يضيف/يعدل/يمسح بنود أي طلب
create or replace function public.admin_set_request_items(p_id uuid, p_items jsonb)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  item jsonb;
begin
  if not public.is_admin() then
    return false;
  end if;
  delete from public.request_items where request_id = p_id;
  for item in select * from jsonb_array_elements(coalesce(p_items, '[]'::jsonb)) loop
    insert into public.request_items (request_id, product_id, name, unit_price, quantity)
    values (
      p_id,
      nullif(item->>'product_id', '')::uuid,
      coalesce(item->>'name', 'بند'),
      coalesce((item->>'unit_price')::numeric, 0),
      greatest(coalesce((item->>'quantity')::integer, 1), 1)
    );
  end loop;
  return true;
end;
$$;
revoke all on function public.admin_set_request_items(uuid, jsonb) from public;
grant execute on function public.admin_set_request_items(uuid, jsonb) to authenticated;

-- المشرف يدير الكتالوج
create or replace function public.admin_upsert_product(
  p_id uuid default null,
  p_name text default null,
  p_category text default null,
  p_price numeric default null,
  p_active boolean default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id uuid;
begin
  if not public.is_admin() then
    return null;
  end if;
  if p_id is null then
    insert into public.products (name, category, price, active)
    values (coalesce(p_name, 'بند'), coalesce(p_category, 'مستلزمات'), coalesce(p_price, 0), coalesce(p_active, true))
    returning id into v_id;
  else
    update public.products pr
    set name = coalesce(p_name, pr.name),
        category = coalesce(p_category, pr.category),
        price = coalesce(p_price, pr.price),
        active = coalesce(p_active, pr.active)
    where pr.id = p_id
    returning pr.id into v_id;
  end if;
  return v_id;
end;
$$;
revoke all on function public.admin_upsert_product(uuid, text, text, numeric, boolean) from public;
grant execute on function public.admin_upsert_product(uuid, text, text, numeric, boolean) to authenticated;

-- شاشة التتبع: الحالة + التقييم + المستلزمات
drop function if exists public.request_status(uuid);
create or replace function public.request_status(p_id uuid)
returns table (status text, rating int, supplies_note text)
language sql
security definer
set search_path = public
as $$
  select r.status, r.rating, r.supplies_note from public.requests r where r.id = p_id;
$$;
revoke all on function public.request_status(uuid) from public;
grant execute on function public.request_status(uuid) to anon, authenticated;

-- بذرة الكتالوج (أسعار سوق مصري حقيقية — اتقرأت ٢١ ديسمبر ٢٠٢٦)
insert into public.products (name, category, price) values
  ('شاش معقم ١٠×١٠ سم (قطعة)', 'ضمادات', 5),
  ('قطن طبي ١٠٠ جم', 'ضمادات', 20),
  ('شريط لاصق طبي ٢.٥ سم', 'ضمادات', 20),
  ('لاصقات جروح (١٠ قطع)', 'ضمادات', 40),
  ('سرنجة ٥ سم', 'مستلزمات', 4),
  ('كانيولا ٢٢', 'مستلزمات', 10),
  ('قفازات لاتكس (علبة ١٠٠)', 'مستلزمات', 300),
  ('كمامات طبية (علبة ٥٠)', 'مستلزمات', 40),
  ('بيتادين مطهر ١٢٠ مل', 'أدوية', 85),
  ('محلول ملح ٠.٩٪ ٥٠٠ مل', 'محاليل', 12),
  ('رينجر لاكتات ٥٠٠ مل', 'محاليل', 15),
  ('جلوكوز ٥٪ ٥٠٠ مل', 'محاليل', 36),
  ('محلول جفاف ORS (كيس)', 'أدوية', 34),
  ('كحول إيثيلي ٧٠٪ (لتر)', 'مستلزمات', 130)
on conflict (name) do update set category = excluded.category, price = excluded.price;
