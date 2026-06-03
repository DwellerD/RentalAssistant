-- Prompt 5 patch: allow landlords to read tenant profile names related to
-- their own properties/units/maintenance requests.
--
-- Use this migration when 001 has already been applied.

begin;

drop policy if exists "profiles_landlord_select_related_tenants" on public.profiles;

create policy "profiles_landlord_select_related_tenants"
on public.profiles
for select
using (
  exists (
    select 1
    from public.unit_memberships um
    join public.units u on u.id = um.unit_id
    join public.properties p on p.id = u.property_id
    where um.tenant_user_id = profiles.id
      and p.landlord_user_id = auth.uid()
  )
  or exists (
    select 1
    from public.maintenance_requests mr
    join public.properties p on p.id = mr.property_id
    where mr.tenant_user_id = profiles.id
      and p.landlord_user_id = auth.uid()
  )
);

commit;
