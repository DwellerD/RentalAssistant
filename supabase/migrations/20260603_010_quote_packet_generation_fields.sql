-- Prompt 11: quote packet generation metadata fields.

alter table public.quote_packets
  add column if not exists quote_deadline_on date,
  add column if not exists access_notes text,
  add column if not exists include_landlord_notes boolean not null default false,
  add column if not exists landlord_notes_shared text;

create index if not exists quote_packets_request_created_idx
  on public.quote_packets(maintenance_request_id, created_at desc);
