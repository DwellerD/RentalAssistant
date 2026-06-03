-- RentalAssistant MVP schema
-- Focus: landlords, properties, units, invites, assets, maintenance, reminders, quote packets.

create extension if not exists pgcrypto;

-- =========================
-- Enums
-- =========================
create type public.profile_role as enum ('landlord', 'tenant');
create type public.unit_membership_role as enum ('tenant');
create type public.unit_status as enum ('active', 'vacant', 'offline');
create type public.asset_photo_kind as enum ('photo', 'manual', 'receipt');
create type public.request_status as enum (
  'submitted',
  'triaged',
  'in_progress',
  'waiting_parts',
  'resolved',
  'closed'
);
create type public.request_urgency as enum ('low', 'medium', 'high', 'emergency');
create type public.reminder_type as enum (
  'filter_replacement',
  'warranty_expiring',
  'end_of_life',
  'smoke_detector_battery',
  'hvac_service',
  'custom'
);
create type public.reminder_status as enum ('scheduled', 'completed', 'dismissed');
create type public.quote_packet_status as enum ('draft', 'shared', 'archived');

-- =========================
-- Core tables
-- =========================
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role public.profile_role not null,
  full_name text,
  phone text,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table public.properties (
  id uuid primary key default gen_random_uuid(),
  landlord_user_id uuid not null references public.profiles(id) on delete restrict,
  name text not null,
  street_1 text,
  street_2 text,
  city text,
  state_region text,
  postal_code text,
  country text default 'US',
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table public.units (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  unit_label text not null,
  status public.unit_status not null default 'active',
  floor_plan text,
  bedroom_count numeric(4,1),
  bathroom_count numeric(4,1),
  square_feet integer,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  unique(property_id, unit_label)
);

create table public.unit_memberships (
  id uuid primary key default gen_random_uuid(),
  unit_id uuid not null references public.units(id) on delete cascade,
  tenant_user_id uuid not null references public.profiles(id) on delete cascade,
  membership_role public.unit_membership_role not null default 'tenant',
  active boolean not null default true,
  moved_in_on date,
  moved_out_on date,
  created_at timestamptz not null default timezone('utc', now()),
  unique(unit_id, tenant_user_id)
);

create table public.unit_invites (
  id uuid primary key default gen_random_uuid(),
  unit_id uuid not null references public.units(id) on delete cascade,
  invite_code text not null unique,
  invited_email text,
  expires_at timestamptz,
  created_by_landlord_user_id uuid not null references public.profiles(id) on delete restrict,
  redeemed_at timestamptz,
  redeemed_by_user_id uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default timezone('utc', now())
);

create table public.assets (
  id uuid primary key default gen_random_uuid(),
  unit_id uuid not null references public.units(id) on delete cascade,
  name text not null,
  category text not null,
  room_location text,
  brand text,
  model_number text,
  serial_number text,
  install_date date,
  purchase_date date,
  warranty_expires_on date,
  expected_end_of_life_on date,
  filter_or_part_info text,
  notes text,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table public.asset_files (
  id uuid primary key default gen_random_uuid(),
  asset_id uuid not null references public.assets(id) on delete cascade,
  file_kind public.asset_photo_kind not null,
  storage_bucket text not null,
  storage_path text not null,
  original_filename text,
  uploaded_by_user_id uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default timezone('utc', now())
);

create table public.maintenance_requests (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  unit_id uuid not null references public.units(id) on delete cascade,
  tenant_user_id uuid not null references public.profiles(id) on delete restrict,
  related_asset_id uuid references public.assets(id) on delete set null,
  title text not null,
  description text not null,
  category text,
  urgency public.request_urgency not null default 'medium',
  status public.request_status not null default 'submitted',
  tenant_notes text,
  landlord_notes text,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table public.maintenance_request_photos (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.maintenance_requests(id) on delete cascade,
  storage_bucket text not null,
  storage_path text not null,
  original_filename text,
  uploaded_by_user_id uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default timezone('utc', now())
);

create table public.maintenance_reminders (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  unit_id uuid references public.units(id) on delete cascade,
  asset_id uuid references public.assets(id) on delete set null,
  reminder_type public.reminder_type not null,
  title text not null,
  details text,
  due_on date not null,
  repeat_interval_days integer,
  status public.reminder_status not null default 'scheduled',
  completed_on date,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  check (repeat_interval_days is null or repeat_interval_days > 0)
);

create table public.quote_packets (
  id uuid primary key default gen_random_uuid(),
  maintenance_request_id uuid not null references public.maintenance_requests(id) on delete cascade,
  landlord_user_id uuid not null references public.profiles(id) on delete restrict,
  contractor_name text,
  contractor_email text,
  contractor_phone text,
  summary text,
  scope_of_work text,
  status public.quote_packet_status not null default 'draft',
  share_token text unique,
  share_expires_at timestamptz,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table public.quote_packet_items (
  id uuid primary key default gen_random_uuid(),
  quote_packet_id uuid not null references public.quote_packets(id) on delete cascade,
  line_number integer not null,
  description text not null,
  quantity numeric(10,2),
  unit text,
  notes text,
  created_at timestamptz not null default timezone('utc', now()),
  unique(quote_packet_id, line_number)
);

-- =========================
-- Indexes
-- =========================
create index properties_landlord_idx on public.properties(landlord_user_id);
create index units_property_idx on public.units(property_id);
create index unit_memberships_tenant_idx on public.unit_memberships(tenant_user_id) where active = true;
create index unit_invites_unit_idx on public.unit_invites(unit_id);
create index assets_unit_idx on public.assets(unit_id);
create index maintenance_requests_property_idx on public.maintenance_requests(property_id);
create index maintenance_requests_unit_idx on public.maintenance_requests(unit_id);
create index maintenance_requests_tenant_idx on public.maintenance_requests(tenant_user_id);
create index maintenance_requests_status_idx on public.maintenance_requests(status);
create index reminders_property_due_idx on public.maintenance_reminders(property_id, due_on);
create index reminders_unit_idx on public.maintenance_reminders(unit_id);
create index quote_packets_request_idx on public.quote_packets(maintenance_request_id);
create index quote_packets_landlord_idx on public.quote_packets(landlord_user_id);

-- =========================
-- Updated-at trigger
-- =========================
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = timezone('utc', now());
  return new;
end;
$$;

create trigger set_updated_at_profiles
before update on public.profiles
for each row execute function public.set_updated_at();

create trigger set_updated_at_properties
before update on public.properties
for each row execute function public.set_updated_at();

create trigger set_updated_at_units
before update on public.units
for each row execute function public.set_updated_at();

create trigger set_updated_at_assets
before update on public.assets
for each row execute function public.set_updated_at();

create trigger set_updated_at_maintenance_requests
before update on public.maintenance_requests
for each row execute function public.set_updated_at();

create trigger set_updated_at_maintenance_reminders
before update on public.maintenance_reminders
for each row execute function public.set_updated_at();

create trigger set_updated_at_quote_packets
before update on public.quote_packets
for each row execute function public.set_updated_at();

-- =========================
-- Auth/RLS helper functions
-- =========================
create or replace function public.is_landlord(user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = user_id
      and p.role = 'landlord'
  );
$$;

create or replace function public.property_is_owned_by_user(property_uuid uuid, user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.properties p
    where p.id = property_uuid
      and p.landlord_user_id = user_id
  );
$$;

create or replace function public.unit_is_owned_by_user(unit_uuid uuid, user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.units u
    join public.properties p on p.id = u.property_id
    where u.id = unit_uuid
      and p.landlord_user_id = user_id
  );
$$;

create or replace function public.user_is_active_tenant_for_unit(unit_uuid uuid, user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.unit_memberships um
    where um.unit_id = unit_uuid
      and um.tenant_user_id = user_id
      and um.active = true
  );
$$;

-- Redeem invite via RPC so invite rows are not broadly readable by tenants.
create or replace function public.redeem_unit_invite(invite_code_input text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  invite_row public.unit_invites;
  current_user_id uuid := auth.uid();
begin
  if current_user_id is null then
    raise exception 'Authentication required';
  end if;

  select *
  into invite_row
  from public.unit_invites ui
  where ui.invite_code = invite_code_input
    and ui.redeemed_at is null
    and (ui.expires_at is null or ui.expires_at > timezone('utc', now()))
  limit 1;

  if invite_row.id is null then
    raise exception 'Invalid or expired invite code';
  end if;

  -- Ensure the authenticated user has a profile row. Tenants can be created lazily
  -- when they redeem their first invite.
  insert into public.profiles (id, role)
  values (current_user_id, 'tenant')
  on conflict (id) do nothing;

  insert into public.unit_memberships (unit_id, tenant_user_id, membership_role, active)
  values (invite_row.unit_id, current_user_id, 'tenant', true)
  on conflict (unit_id, tenant_user_id)
  do update set active = true;

  update public.unit_invites
  set redeemed_at = timezone('utc', now()),
      redeemed_by_user_id = current_user_id
  where id = invite_row.id;

  return invite_row.unit_id;
end;
$$;

grant execute on function public.redeem_unit_invite(text) to authenticated;

-- =========================
-- RLS
-- =========================
alter table public.profiles enable row level security;
alter table public.properties enable row level security;
alter table public.units enable row level security;
alter table public.unit_memberships enable row level security;
alter table public.unit_invites enable row level security;
alter table public.assets enable row level security;
alter table public.asset_files enable row level security;
alter table public.maintenance_requests enable row level security;
alter table public.maintenance_request_photos enable row level security;
alter table public.maintenance_reminders enable row level security;
alter table public.quote_packets enable row level security;
alter table public.quote_packet_items enable row level security;

-- Profiles
create policy "profiles_select_own"
on public.profiles
for select
using (id = auth.uid());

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

create policy "profiles_insert_own"
on public.profiles
for insert
with check (id = auth.uid());

create policy "profiles_update_own"
on public.profiles
for update
using (id = auth.uid())
with check (id = auth.uid());

-- Properties
create policy "properties_landlord_all"
on public.properties
for all
using (landlord_user_id = auth.uid() and public.is_landlord(auth.uid()))
with check (landlord_user_id = auth.uid() and public.is_landlord(auth.uid()));

-- Units
create policy "units_select_landlord_or_tenant"
on public.units
for select
using (
  public.unit_is_owned_by_user(id, auth.uid())
  or public.user_is_active_tenant_for_unit(id, auth.uid())
);

create policy "units_mutate_landlord_only"
on public.units
for all
using (public.unit_is_owned_by_user(id, auth.uid()))
with check (public.property_is_owned_by_user(property_id, auth.uid()));

-- Unit memberships
create policy "unit_memberships_select_landlord_or_member"
on public.unit_memberships
for select
using (
  tenant_user_id = auth.uid()
  or public.unit_is_owned_by_user(unit_id, auth.uid())
);

create policy "unit_memberships_landlord_mutation"
on public.unit_memberships
for all
using (public.unit_is_owned_by_user(unit_id, auth.uid()))
with check (public.unit_is_owned_by_user(unit_id, auth.uid()));

-- Unit invites
create policy "unit_invites_landlord_select"
on public.unit_invites
for select
using (public.unit_is_owned_by_user(unit_id, auth.uid()));

create policy "unit_invites_landlord_mutation"
on public.unit_invites
for all
using (public.unit_is_owned_by_user(unit_id, auth.uid()))
with check (
  public.unit_is_owned_by_user(unit_id, auth.uid())
  and created_by_landlord_user_id = auth.uid()
);

-- Assets
create policy "assets_select_landlord_or_tenant"
on public.assets
for select
using (
  public.unit_is_owned_by_user(unit_id, auth.uid())
  or public.user_is_active_tenant_for_unit(unit_id, auth.uid())
);

create policy "assets_landlord_mutation"
on public.assets
for all
using (public.unit_is_owned_by_user(unit_id, auth.uid()))
with check (public.unit_is_owned_by_user(unit_id, auth.uid()));

-- Asset files
create policy "asset_files_select_landlord_or_tenant"
on public.asset_files
for select
using (
  exists (
    select 1
    from public.assets a
    where a.id = asset_id
      and (
        public.unit_is_owned_by_user(a.unit_id, auth.uid())
        or public.user_is_active_tenant_for_unit(a.unit_id, auth.uid())
      )
  )
);

create policy "asset_files_landlord_insert"
on public.asset_files
for insert
with check (
  uploaded_by_user_id = auth.uid()
  and exists (
    select 1
    from public.assets a
    where a.id = asset_id
      and public.unit_is_owned_by_user(a.unit_id, auth.uid())
  )
);

create policy "asset_files_landlord_delete"
on public.asset_files
for delete
using (
  exists (
    select 1
    from public.assets a
    where a.id = asset_id
      and public.unit_is_owned_by_user(a.unit_id, auth.uid())
  )
);

-- Maintenance requests
create policy "maintenance_requests_select_landlord_or_tenant"
on public.maintenance_requests
for select
using (
  public.property_is_owned_by_user(property_id, auth.uid())
  or (
    tenant_user_id = auth.uid()
    and public.user_is_active_tenant_for_unit(unit_id, auth.uid())
  )
);

create policy "maintenance_requests_insert_tenant"
on public.maintenance_requests
for insert
with check (
  tenant_user_id = auth.uid()
  and public.user_is_active_tenant_for_unit(unit_id, auth.uid())
  and exists (
    select 1
    from public.units u
    where u.id = unit_id
      and u.property_id = property_id
  )
);

create policy "maintenance_requests_update_landlord"
on public.maintenance_requests
for update
using (public.property_is_owned_by_user(property_id, auth.uid()))
with check (public.property_is_owned_by_user(property_id, auth.uid()));

-- Maintenance request photos
create policy "maintenance_request_photos_select_related_access"
on public.maintenance_request_photos
for select
using (
  exists (
    select 1
    from public.maintenance_requests mr
    where mr.id = request_id
      and (
        public.property_is_owned_by_user(mr.property_id, auth.uid())
        or (
          mr.tenant_user_id = auth.uid()
          and public.user_is_active_tenant_for_unit(mr.unit_id, auth.uid())
        )
      )
  )
);

create policy "maintenance_request_photos_insert_related_access"
on public.maintenance_request_photos
for insert
with check (
  uploaded_by_user_id = auth.uid()
  and exists (
    select 1
    from public.maintenance_requests mr
    where mr.id = request_id
      and (
        public.property_is_owned_by_user(mr.property_id, auth.uid())
        or (
          mr.tenant_user_id = auth.uid()
          and public.user_is_active_tenant_for_unit(mr.unit_id, auth.uid())
        )
      )
  )
);

create policy "maintenance_request_photos_delete_landlord"
on public.maintenance_request_photos
for delete
using (
  exists (
    select 1
    from public.maintenance_requests mr
    where mr.id = request_id
      and public.property_is_owned_by_user(mr.property_id, auth.uid())
  )
);

-- Maintenance reminders
create policy "maintenance_reminders_landlord_all"
on public.maintenance_reminders
for all
using (public.property_is_owned_by_user(property_id, auth.uid()))
with check (public.property_is_owned_by_user(property_id, auth.uid()));

-- Quote packets
create policy "quote_packets_landlord_all"
on public.quote_packets
for all
using (landlord_user_id = auth.uid() and public.is_landlord(auth.uid()))
with check (
  landlord_user_id = auth.uid()
  and public.is_landlord(auth.uid())
  and exists (
    select 1
    from public.maintenance_requests mr
    join public.properties p on p.id = mr.property_id
    where mr.id = maintenance_request_id
      and p.landlord_user_id = auth.uid()
  )
);

create policy "quote_packet_items_landlord_all"
on public.quote_packet_items
for all
using (
  exists (
    select 1
    from public.quote_packets qp
    where qp.id = quote_packet_id
      and qp.landlord_user_id = auth.uid()
  )
)
with check (
  exists (
    select 1
    from public.quote_packets qp
    where qp.id = quote_packet_id
      and qp.landlord_user_id = auth.uid()
  )
);

-- =========================
-- Practical defaults
-- =========================
-- Keep invite codes compact but unique enough for MVP.
create or replace function public.generate_invite_code()
returns text
language sql
volatile
as $$
  select upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 10));
$$;
