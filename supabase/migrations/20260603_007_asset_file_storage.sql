-- Prompt 8 patch: storage bucket + policies for landlord-managed asset files.
-- Run after core schema migrations.

begin;

insert into storage.buckets (id, name, public)
values ('unit-asset-files', 'unit-asset-files', false)
on conflict (id) do nothing;

drop policy if exists "asset_files_landlord_upload" on storage.objects;
create policy "asset_files_landlord_upload"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'unit-asset-files'
  and split_part(name, '/', 1) = auth.uid()::text
);

drop policy if exists "asset_files_landlord_read_related" on storage.objects;
create policy "asset_files_landlord_read_related"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'unit-asset-files'
  and exists (
    select 1
    from public.asset_files af
    join public.assets a on a.id = af.asset_id
    join public.units u on u.id = a.unit_id
    join public.properties p on p.id = u.property_id
    where af.storage_path = storage.objects.name
      and p.landlord_user_id = auth.uid()
  )
);

drop policy if exists "asset_files_landlord_delete" on storage.objects;
create policy "asset_files_landlord_delete"
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'unit-asset-files'
  and split_part(name, '/', 1) = auth.uid()::text
);

commit;
