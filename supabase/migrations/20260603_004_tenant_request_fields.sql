-- Prompt 7 patch: tenant-facing maintenance request fields.
-- Run after 001, 002, and 003.

begin;

alter table public.maintenance_requests
  add column if not exists room_location text,
  add column if not exists entry_preference text;

alter table public.maintenance_requests
  drop constraint if exists maintenance_requests_entry_preference_check;

alter table public.maintenance_requests
  add constraint maintenance_requests_entry_preference_check
  check (
    entry_preference is null
    or entry_preference in ('allow_entry', 'do_not_allow_entry', 'coordinate_first')
  );

commit;
