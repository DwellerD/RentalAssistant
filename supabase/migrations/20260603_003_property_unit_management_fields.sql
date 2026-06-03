-- Prompt 6 patch: add practical MVP fields for property/unit management.
-- Run after 001 and 002.

begin;

alter table public.properties
  add column if not exists property_type text,
  add column if not exists notes text,
  add column if not exists archived_at timestamptz;

alter table public.units
  add column if not exists unit_type text,
  add column if not exists notes text;

create index if not exists properties_archived_at_idx on public.properties(archived_at);

commit;
