-- المشرف (أو مفتاح الخدمة) يقدر يضيف ممرض حتى لو تسجيل الممرضين مقفول.
create or replace function public.profiles_guard()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.role = 'nurse' and not public.setting_on('feature_nurse_signup') then
    if coalesce(current_setting('request.jwt.claims', true)::jsonb->>'role', '') = 'service_role'
       or public.is_admin() then
      return new;
    end if;
    raise exception 'تسجيل الممرضين متوقف حاليًا' using errcode = 'P0001';
  end if;
  return new;
end;
$$;
