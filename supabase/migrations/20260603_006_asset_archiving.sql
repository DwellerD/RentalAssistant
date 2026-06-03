-- Prompt 8 patch: optional asset archiving support.
-- Run after prior migrations.

begin;

alter table public.assets
  add column if not exists archived_at timestamptz;

create index if not exists assets_archived_at_idx on public.assets(archived_at);

commit;
