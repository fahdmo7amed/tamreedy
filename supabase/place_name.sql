-- تمريضي 1.5.2: اسم المكان المقروء على الطلب (بيتخزن مرة واحدة من Nominatim).
alter table public.requests add column if not exists place_name text;

create or replace function public.set_request_place(p_id uuid, p_place text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.requests r
  set place_name = nullif(btrim(coalesce(p_place, '')), '')
  where r.id = p_id and (r.place_name is null or r.place_name = '');
  return found;
end;
$$;
revoke all on function public.set_request_place(uuid, text) from public;
grant execute on function public.set_request_place(uuid, text) to anon, authenticated;
