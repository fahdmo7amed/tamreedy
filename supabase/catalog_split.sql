-- تمريضي 1.8.1: فصل الكتالوج: تمريض / تحاليل / منتجات.

alter table public.services add column if not exists kind text not null default 'nursing';
update public.services set kind = case when category = 'تمريض' then 'nursing' else 'lab' end;
alter table public.services drop constraint if exists services_kind_check;
alter table public.services add constraint services_kind_check check (kind in ('nursing', 'lab'));

create or replace function public.admin_upsert_service(
  p_id uuid default null,
  p_name text default null,
  p_price numeric default null,
  p_share_type text default null,
  p_share_value numeric default null,
  p_active boolean default null,
  p_category text default null,
  p_kind text default null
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
  if p_kind is not null and p_kind not in ('nursing', 'lab') then
    return null;
  end if;
  if p_id is null then
    insert into public.services (name, category, price, nurse_share_type, nurse_share_value, active, kind)
    values (
      coalesce(p_name, 'خدمة'),
      coalesce(p_category, case when coalesce(p_kind, 'nursing') = 'nursing' then 'تمريض' else 'تحاليل' end),
      coalesce(p_price, 0),
      coalesce(p_share_type, 'percent'),
      coalesce(p_share_value, 0),
      coalesce(p_active, true),
      coalesce(p_kind, 'nursing')
    )
    returning id into v_id;
  else
    update public.services s
    set name = coalesce(p_name, s.name),
        category = coalesce(p_category, s.category),
        price = coalesce(p_price, s.price),
        nurse_share_type = coalesce(p_share_type, s.nurse_share_type),
        nurse_share_value = coalesce(p_share_value, s.nurse_share_value),
        active = coalesce(p_active, s.active),
        kind = coalesce(p_kind, s.kind)
    where s.id = p_id
    returning s.id into v_id;
  end if;
  return v_id;
end;
$$;
revoke all on function public.admin_upsert_service(uuid, text, numeric, text, numeric, boolean, text, text) from public;
grant execute on function public.admin_upsert_service(uuid, text, numeric, text, numeric, boolean, text, text) to authenticated;
