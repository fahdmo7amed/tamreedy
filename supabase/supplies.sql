-- تمريضي 1.8: ملاحظة المستلزمات اللي المريض بيجيبها (مش بتتضاف على المبلغ).

alter table public.requests add column if not exists supplies_note text;

-- الممرض بيكتبها على الطلب اللي هو ماسكه وبس، وبعد ما يقبله.
create or replace function public.nurse_set_supplies(p_id uuid, p_note text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.requests r
  set supplies_note = nullif(btrim(coalesce(p_note, '')), ''),
      updated_at = now()
  where r.id = p_id
    and r.nurse_id = auth.uid()
    and r.status in ('accepted', 'completed', 'done');
  return found;
end;
$$;
revoke all on function public.nurse_set_supplies(uuid, text) from public;
grant execute on function public.nurse_set_supplies(uuid, text) to authenticated;

-- المريض يشوف الملاحظة على شاشة التتبع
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
