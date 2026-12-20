-- تمريضي 1.8.2: أقسام الكتالوج: تمريض عام / تحاليل / رعاية كبار السن.

alter table public.services add column if not exists section text;
update public.services set section = 'lab' where kind = 'lab' or category <> 'تمريض';
update public.services
set section = 'elderly'
where kind <> 'lab' and name in ('رعاية مسنين', 'حضور ليلة');
update public.services
set section = 'nursing_general'
where section is null;
alter table public.services drop constraint if exists services_section_check;
alter table public.services add constraint services_section_check
  check (section in ('nursing_general', 'lab', 'elderly'));

create or replace function public.admin_upsert_service(
  p_id uuid default null,
  p_name text default null,
  p_price numeric default null,
  p_share_type text default null,
  p_share_value numeric default null,
  p_active boolean default null,
  p_category text default null,
  p_kind text default null,
  p_section text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id uuid;
  v_section text;
begin
  if not public.is_admin() then
    return null;
  end if;
  if p_section is not null and p_section not in ('nursing_general', 'lab', 'elderly') then
    return null;
  end if;
  v_section := p_section;
  if p_id is null then
    insert into public.services (name, category, price, nurse_share_type, nurse_share_value, active, kind, section)
    values (
      coalesce(p_name, 'خدمة'),
      coalesce(p_category, case when coalesce(v_section, 'nursing_general') = 'lab' then 'تحاليل' else 'تمريض' end),
      coalesce(p_price, 0),
      coalesce(p_share_type, 'percent'),
      coalesce(p_share_value, 0),
      coalesce(p_active, true),
      case when coalesce(v_section, 'nursing_general') = 'lab' then 'lab' else 'nursing' end,
      coalesce(v_section, 'nursing_general')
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
        section = coalesce(v_section, s.section),
        kind = case when coalesce(v_section, s.section) = 'lab' then 'lab' else 'nursing' end
    where s.id = p_id
    returning s.id into v_id;
  end if;
  return v_id;
end;
$$;
revoke all on function public.admin_upsert_service(uuid, text, numeric, text, numeric, boolean, text, text, text) from public;
grant execute on function public.admin_upsert_service(uuid, text, numeric, text, numeric, boolean, text, text, text) to authenticated;
