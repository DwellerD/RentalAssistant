-- Prompt 10: reminder enhancements for maintenance and safety workflows.

alter type public.reminder_type add value if not exists 'recurring_maintenance';
alter type public.reminder_type add value if not exists 'safety_check';
alter type public.reminder_type add value if not exists 'smoke_detector_check';

create index if not exists reminders_asset_due_idx
  on public.maintenance_reminders(asset_id, due_on);

create index if not exists reminders_status_due_idx
  on public.maintenance_reminders(status, due_on);
