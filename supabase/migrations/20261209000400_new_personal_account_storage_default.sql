begin;

create table public.life_pilot_registration_settings (
  singleton boolean primary key default true check (singleton),
  default_storage text not null check (default_storage in ('local', 'cloud'))
);

insert into public.life_pilot_registration_settings (default_storage) values ('local');

alter table public.life_pilot_registration_settings enable row level security;
revoke all on public.life_pilot_registration_settings from public, anon, authenticated;

create function public.life_pilot_admin_registration_storage(p_storage text default null)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_storage text;
begin
  if not coalesce(public.life_pilot_is_admin(), false) then
    raise exception 'administrator_required' using errcode = '42501';
  end if;

  if p_storage is not null then
    if p_storage not in ('local', 'cloud') then
      raise exception 'invalid_default_storage' using errcode = '22023';
    end if;
    update public.life_pilot_registration_settings
       set default_storage = p_storage
     where singleton;
  end if;

  select default_storage into strict v_storage
    from public.life_pilot_registration_settings where singleton;
  return v_storage;
end;
$$;

revoke all on function public.life_pilot_admin_registration_storage(text) from public, anon, authenticated;
grant execute on function public.life_pilot_admin_registration_storage(text) to authenticated;

commit;
