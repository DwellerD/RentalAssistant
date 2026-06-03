-- Prompt 7 patch: storage bucket + policies for tenant maintenance request photos.
-- Run after core schema migrations.

begin;

insert into storage.buckets (id, name, public)
values ('maintenance-request-photos', 'maintenance-request-photos', false)
on conflict (id) do nothing;

drop policy if exists "request_photos_tenant_upload" on storage.objects;
create policy "request_photos_tenant_upload"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'maintenance-request-photos'
  and split_part(name, '/', 1) = auth.uid()::text
);

drop policy if exists "request_photos_tenant_read_own" on storage.objects;
create policy "request_photos_tenant_read_own"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'maintenance-request-photos'
  and split_part(name, '/', 1) = auth.uid()::text
);

drop policy if exists "request_photos_landlord_read_related" on storage.objects;
create policy "request_photos_landlord_read_related"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'maintenance-request-photos'
  and exists (
    select 1
    from public.maintenance_requests mr
    join public.properties p on p.id = mr.property_id
    where mr.id::text = split_part(name, '/', 2)
      and p.landlord_user_id = auth.uid()
  )
);

commit;
