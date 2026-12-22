-- تمريضي 1.11.0: حساب المريض (إيميل وباسورد) وربط الطلبات بيه.
alter table public.requests add column if not exists patient_user_id uuid;

create or replace function public.requests_attach_patient()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.patient_user_id is null and auth.uid() is not null then
    new.patient_user_id := auth.uid();
  end if;
  return new;
end;
$$;
drop trigger if exists requests_attach_patient on public.requests;
create trigger requests_attach_patient before insert on public.requests
  for each row execute function public.requests_attach_patient();

drop policy if exists "requests patient read own" on public.requests;
create policy "requests patient read own"
  on public.requests for select
  to authenticated
  using (patient_user_id = auth.uid());

create index if not exists requests_patient_user_idx on public.requests (patient_user_id);

create or replace function public.my_orders()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(jsonb_agg(x order by x.created_at desc), '[]'::jsonb)
  from (
    select r.id, r.service_type, r.status, r.created_at, r.governorate, r.markaz,
           r.address, r.service_price, r.items_total, r.total_amount, r.rating,
           r.nurse_name, r.payment_method
    from public.requests r
    where r.patient_user_id = auth.uid()
    order by r.created_at desc
    limit 100
  ) x;
$$;
revoke all on function public.my_orders() from public;
grant execute on function public.my_orders() to authenticated;
