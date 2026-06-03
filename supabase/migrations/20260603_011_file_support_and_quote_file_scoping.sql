-- Prompt 12: add warranty document uploads and explicit quote file scoping.

alter type public.asset_photo_kind add value if not exists 'warranty_document';

alter table public.quote_packets
  add column if not exists included_request_photo_ids uuid[] not null default '{}',
  add column if not exists included_asset_file_ids uuid[] not null default '{}';
