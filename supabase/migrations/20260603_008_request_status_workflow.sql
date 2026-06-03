-- Prompt 9 patch: practical landlord request status workflow.
-- Run after prior migrations.

begin;

alter type public.request_status add value if not exists 'new';
alter type public.request_status add value if not exists 'reviewing';
alter type public.request_status add value if not exists 'quote_requested';
alter type public.request_status add value if not exists 'scheduled';
alter type public.request_status add value if not exists 'completed';
alter type public.request_status add value if not exists 'denied_canceled';

-- Normalize legacy statuses to the current practical flow labels.
update public.maintenance_requests
set status = 'new'
where status = 'submitted';

update public.maintenance_requests
set status = 'reviewing'
where status = 'triaged';

update public.maintenance_requests
set status = 'quote_requested'
where status = 'waiting_parts';

update public.maintenance_requests
set status = 'completed'
where status in ('resolved', 'closed');

alter table public.maintenance_requests
  alter column status set default 'new';

commit;
