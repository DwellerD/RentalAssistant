-- Prompt 14: practical MVP test data for QA.
-- Idempotent-ish seed script using fixed IDs and upserts.
--
-- Bootstrap behavior:
-- - If no landlord profile exists, script tries to use first auth user.
-- - If auth.users is empty, script attempts to create synthetic auth users + profiles.
-- - If environment blocks auth.users inserts, script exits with NOTICE (no hard error).

begin;

do $$
declare
  landlord_id uuid;
  bootstrap_user_id uuid;
  auth_instance_id uuid;
  seed_landlord_user_id uuid := '90000000-0000-0000-0000-000000000001';
  seed_tenant_user_id_a uuid := '90000000-0000-0000-0000-000000000002';
  seed_tenant_user_id_b uuid := '90000000-0000-0000-0000-000000000003';
  tenant_ids uuid[];
  tenant_a uuid;
  tenant_b uuid;
  synthetic_tenant boolean := false;
  status_new text;
  status_reviewing text;
  status_quote_requested text;
  status_completed text;
  reminder_smoke_check text;
  reminder_recurring text;
begin
  select p.id
  into landlord_id
  from public.profiles p
  where p.role = 'landlord'
  order by p.created_at asc
  limit 1;

  if landlord_id is null then
    -- Try bootstrapping a landlord profile from an existing auth user.
    select u.id
    into bootstrap_user_id
    from auth.users u
    order by u.created_at asc
    limit 1;

    if bootstrap_user_id is not null then
      insert into public.profiles (id, role, full_name)
      values (bootstrap_user_id, 'landlord', null)
      on conflict (id) do update set role = 'landlord';

      landlord_id := bootstrap_user_id;
      raise notice 'Prompt 14 seed: bootstrapped landlord profile from first auth user (%).', bootstrap_user_id;
    end if;
  end if;

  if landlord_id is null then
    begin
      -- Attempt synthetic auth/profile bootstrap for completely empty projects.
      select coalesce(
        (select u.instance_id from auth.users u order by u.created_at asc limit 1),
        '00000000-0000-0000-0000-000000000000'::uuid
      )
      into auth_instance_id;

      insert into auth.users (
        instance_id,
        id,
        aud,
        role,
        email,
        encrypted_password,
        email_confirmed_at,
        raw_app_meta_data,
        raw_user_meta_data,
        created_at,
        updated_at,
        confirmation_token,
        recovery_token,
        email_change_token_new,
        email_change_token_current,
        phone_change_token,
        reauthentication_token
      )
      values
        (
          auth_instance_id,
          seed_landlord_user_id,
          'authenticated',
          'authenticated',
          'seed.landlord@rentalassistant.local',
          crypt('ChangeMe123!', gen_salt('bf')),
          timezone('utc', now()),
          '{"provider":"email","providers":["email"]}'::jsonb,
          '{}'::jsonb,
          timezone('utc', now()),
          timezone('utc', now()),
          '',
          '',
          '',
          '',
          '',
          ''
        ),
        (
          auth_instance_id,
          seed_tenant_user_id_a,
          'authenticated',
          'authenticated',
          'seed.tenant1@rentalassistant.local',
          crypt('ChangeMe123!', gen_salt('bf')),
          timezone('utc', now()),
          '{"provider":"email","providers":["email"]}'::jsonb,
          '{}'::jsonb,
          timezone('utc', now()),
          timezone('utc', now()),
          '',
          '',
          '',
          '',
          '',
          ''
        ),
        (
          auth_instance_id,
          seed_tenant_user_id_b,
          'authenticated',
          'authenticated',
          'seed.tenant2@rentalassistant.local',
          crypt('ChangeMe123!', gen_salt('bf')),
          timezone('utc', now()),
          '{"provider":"email","providers":["email"]}'::jsonb,
          '{}'::jsonb,
          timezone('utc', now()),
          timezone('utc', now()),
          '',
          '',
          '',
          '',
          '',
          ''
        )
      on conflict (id) do nothing;

      insert into public.profiles (id, role, full_name)
      values
        (seed_landlord_user_id, 'landlord', 'Seed Landlord'),
        (seed_tenant_user_id_a, 'tenant', 'Seed Tenant 1'),
        (seed_tenant_user_id_b, 'tenant', 'Seed Tenant 2')
      on conflict (id) do update
        set role = excluded.role,
            full_name = excluded.full_name;

      landlord_id := seed_landlord_user_id;
      raise notice 'Prompt 14 seed: created synthetic auth users + profiles for landlord/tenant QA.';
    exception when others then
      raise notice 'Prompt 14 seed: unable to bootstrap auth users (%). Sign up once in the app, then rerun this seed.', sqlerrm;
      return;
    end;
  end if;

  select coalesce(array_agg(p.id order by p.created_at asc), '{}'::uuid[])
  into tenant_ids
  from (
    select id, created_at
    from public.profiles
    where role = 'tenant'
    order by created_at asc
    limit 2
  ) p;

  if coalesce(array_length(tenant_ids, 1), 0) = 0 then
    tenant_a := landlord_id;
    tenant_b := landlord_id;
    synthetic_tenant := true;
    raise notice 'No tenant profiles found; using landlord profile as synthetic tenant for request/reminder seed rows.';
  elsif array_length(tenant_ids, 1) = 1 then
    tenant_a := tenant_ids[1];
    tenant_b := tenant_ids[1];
  else
    tenant_a := tenant_ids[1];
    tenant_b := tenant_ids[2];
  end if;

  -- Backward-compatible enum labels when status/reminder migrations are missing.
  if exists (
    select 1
    from pg_type t
    join pg_enum e on e.enumtypid = t.oid
    where t.typname = 'request_status'
      and e.enumlabel = 'new'
  ) then
    status_new := 'new';
  else
    status_new := 'submitted';
  end if;

  if exists (
    select 1
    from pg_type t
    join pg_enum e on e.enumtypid = t.oid
    where t.typname = 'request_status'
      and e.enumlabel = 'reviewing'
  ) then
    status_reviewing := 'reviewing';
  elsif exists (
    select 1
    from pg_type t
    join pg_enum e on e.enumtypid = t.oid
    where t.typname = 'request_status'
      and e.enumlabel = 'triaged'
  ) then
    status_reviewing := 'triaged';
  else
    status_reviewing := status_new;
  end if;

  if exists (
    select 1
    from pg_type t
    join pg_enum e on e.enumtypid = t.oid
    where t.typname = 'request_status'
      and e.enumlabel = 'quote_requested'
  ) then
    status_quote_requested := 'quote_requested';
  elsif exists (
    select 1
    from pg_type t
    join pg_enum e on e.enumtypid = t.oid
    where t.typname = 'request_status'
      and e.enumlabel = 'waiting_parts'
  ) then
    status_quote_requested := 'waiting_parts';
  else
    status_quote_requested := status_new;
  end if;

  if exists (
    select 1
    from pg_type t
    join pg_enum e on e.enumtypid = t.oid
    where t.typname = 'request_status'
      and e.enumlabel = 'completed'
  ) then
    status_completed := 'completed';
  elsif exists (
    select 1
    from pg_type t
    join pg_enum e on e.enumtypid = t.oid
    where t.typname = 'request_status'
      and e.enumlabel = 'resolved'
  ) then
    status_completed := 'resolved';
  else
    status_completed := 'closed';
  end if;

  if exists (
    select 1
    from pg_type t
    join pg_enum e on e.enumtypid = t.oid
    where t.typname = 'reminder_type'
      and e.enumlabel = 'smoke_detector_check'
  ) then
    reminder_smoke_check := 'smoke_detector_check';
  elsif exists (
    select 1
    from pg_type t
    join pg_enum e on e.enumtypid = t.oid
    where t.typname = 'reminder_type'
      and e.enumlabel = 'smoke_detector_battery'
  ) then
    reminder_smoke_check := 'smoke_detector_battery';
  else
    reminder_smoke_check := 'custom';
  end if;

  if exists (
    select 1
    from pg_type t
    join pg_enum e on e.enumtypid = t.oid
    where t.typname = 'reminder_type'
      and e.enumlabel = 'recurring_maintenance'
  ) then
    reminder_recurring := 'recurring_maintenance';
  elsif exists (
    select 1
    from pg_type t
    join pg_enum e on e.enumtypid = t.oid
    where t.typname = 'reminder_type'
      and e.enumlabel = 'hvac_service'
  ) then
    reminder_recurring := 'hvac_service';
  else
    reminder_recurring := 'custom';
  end if;

  -- Properties
  insert into public.properties (
    id,
    landlord_user_id,
    name,
    street_1,
    city,
    state_region,
    postal_code,
    property_type,
    notes
  )
  values
    (
      '10000000-0000-0000-0000-000000000001',
      landlord_id,
      'Maple Court',
      '101 Maple St',
      'Springfield',
      'IL',
      '62701',
      'duplex',
      'Primary QA property'
    ),
    (
      '10000000-0000-0000-0000-000000000002',
      landlord_id,
      'Cedar Flats',
      '202 Cedar Ave',
      'Springfield',
      'IL',
      '62702',
      'multi-family',
      'Secondary QA property'
    )
  on conflict (id) do update set
    name = excluded.name,
    street_1 = excluded.street_1,
    city = excluded.city,
    state_region = excluded.state_region,
    postal_code = excluded.postal_code,
    property_type = excluded.property_type,
    notes = excluded.notes,
    archived_at = null;

  -- Units
  insert into public.units (
    id,
    property_id,
    unit_label,
    status,
    unit_type,
    bedroom_count,
    bathroom_count,
    notes
  )
  values
    ('11000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'A', 'active', '1BR', 1, 1, 'Ground floor'),
    ('11000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000001', 'B', 'active', '2BR', 2, 1, 'Upper floor'),
    ('11000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000002', '101', 'active', 'Studio', 0, 1, 'Corner studio'),
    ('11000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000000002', '102', 'vacant', '1BR', 1, 1, 'Recently turned')
  on conflict (id) do update set
    unit_label = excluded.unit_label,
    status = excluded.status,
    unit_type = excluded.unit_type,
    bedroom_count = excluded.bedroom_count,
    bathroom_count = excluded.bathroom_count,
    notes = excluded.notes;

  -- Active tenant memberships (if synthetic_tenant true these are just for QA mechanics).
  insert into public.unit_memberships (
    id,
    unit_id,
    tenant_user_id,
    membership_role,
    active,
    moved_in_on
  )
  values
    ('12000000-0000-0000-0000-000000000001', '11000000-0000-0000-0000-000000000001', tenant_a, 'tenant', true, current_date - 120),
    ('12000000-0000-0000-0000-000000000002', '11000000-0000-0000-0000-000000000002', tenant_b, 'tenant', true, current_date - 80),
    ('12000000-0000-0000-0000-000000000003', '11000000-0000-0000-0000-000000000003', tenant_a, 'tenant', true, current_date - 45)
  on conflict (id) do update set
    active = excluded.active,
    moved_in_on = excluded.moved_in_on;

  -- Invite examples
  insert into public.unit_invites (
    id,
    unit_id,
    invite_code,
    invited_email,
    expires_at,
    created_by_landlord_user_id
  )
  values
    (
      '13000000-0000-0000-0000-000000000001',
      '11000000-0000-0000-0000-000000000004',
      'QAUNIT102A',
      'prospect1@example.com',
      timezone('utc', now()) + interval '21 days',
      landlord_id
    ),
    (
      '13000000-0000-0000-0000-000000000002',
      '11000000-0000-0000-0000-000000000004',
      'QAUNIT102B',
      'prospect2@example.com',
      timezone('utc', now()) + interval '30 days',
      landlord_id
    )
  on conflict (id) do update set
    invited_email = excluded.invited_email,
    expires_at = excluded.expires_at;

  -- Assets: multiple per unit with varied warranty/EOL windows.
  insert into public.assets (
    id,
    unit_id,
    name,
    category,
    room_location,
    brand,
    model_number,
    serial_number,
    install_date,
    purchase_date,
    warranty_expires_on,
    expected_end_of_life_on,
    filter_or_part_info,
    notes,
    archived_at
  )
  values
    (
      '14000000-0000-0000-0000-000000000001',
      '11000000-0000-0000-0000-000000000001',
      'Furnace - Unit A',
      'hvac',
      'Utility closet',
      'Carrier',
      'CAR-58A2',
      'CAR-A-0001',
      current_date - 2000,
      current_date - 2005,
      current_date + 25,
      current_date + 320,
      '20x25x1 filter every 90 days',
      'Warranty expiring soon',
      null
    ),
    (
      '14000000-0000-0000-0000-000000000002',
      '11000000-0000-0000-0000-000000000001',
      'Water Heater - Unit A',
      'plumbing',
      'Basement',
      'Rheem',
      'RH-40G',
      'RH-A-0002',
      current_date - 3650,
      current_date - 3660,
      current_date - 30,
      current_date - 120,
      null,
      'Past warranty and EOL',
      null
    ),
    (
      '14000000-0000-0000-0000-000000000003',
      '11000000-0000-0000-0000-000000000002',
      'Refrigerator - Unit B',
      'appliance',
      'Kitchen',
      'Whirlpool',
      'WP-RF-22',
      'WP-B-0003',
      current_date - 900,
      current_date - 910,
      current_date + 400,
      current_date + 600,
      'Water filter every 6 months',
      'Healthy asset',
      null
    ),
    (
      '14000000-0000-0000-0000-000000000004',
      '11000000-0000-0000-0000-000000000002',
      'Smoke Detector - Unit B Hall',
      'safety',
      'Hallway',
      'Kidde',
      'KD-SM1',
      'KD-B-0004',
      current_date - 700,
      current_date - 700,
      null,
      current_date + 180,
      'Battery yearly',
      'Safety check candidate',
      null
    ),
    (
      '14000000-0000-0000-0000-000000000005',
      '11000000-0000-0000-0000-000000000003',
      'Range - Unit 101',
      'appliance',
      'Kitchen',
      'GE',
      'GE-RNG-30',
      'GE-C-0005',
      current_date - 1300,
      current_date - 1310,
      current_date + 8,
      current_date + 365,
      null,
      'Warranty very close',
      null
    ),
    (
      '14000000-0000-0000-0000-000000000006',
      '11000000-0000-0000-0000-000000000004',
      'HVAC - Unit 102',
      'hvac',
      'Closet',
      'Lennox',
      'LEN-2T',
      'LEN-D-0006',
      current_date - 600,
      current_date - 620,
      current_date + 240,
      current_date + 1400,
      '16x20x1 filter every 60 days',
      'Vacant unit baseline',
      null
    )
  on conflict (id) do update set
    name = excluded.name,
    warranty_expires_on = excluded.warranty_expires_on,
    expected_end_of_life_on = excluded.expected_end_of_life_on,
    notes = excluded.notes,
    archived_at = null;

  -- Reminders: overdue, due soon, recurring, safety.
  insert into public.maintenance_reminders (
    id,
    property_id,
    unit_id,
    asset_id,
    reminder_type,
    title,
    details,
    due_on,
    repeat_interval_days,
    status,
    completed_on
  )
  values
    (
      '15000000-0000-0000-0000-000000000001',
      '10000000-0000-0000-0000-000000000001',
      '11000000-0000-0000-0000-000000000001',
      '14000000-0000-0000-0000-000000000001',
      'filter_replacement',
      'Replace furnace filter - Unit A',
      'Replace 20x25x1 filter',
      current_date - 5,
      90,
      'scheduled',
      null
    ),
    (
      '15000000-0000-0000-0000-000000000002',
      '10000000-0000-0000-0000-000000000001',
      '11000000-0000-0000-0000-000000000002',
      '14000000-0000-0000-0000-000000000004',
      reminder_smoke_check::public.reminder_type,
      'Smoke detector safety check - Unit B',
      'Test alarm and replace battery if needed',
      current_date + 3,
      180,
      'scheduled',
      null
    ),
    (
      '15000000-0000-0000-0000-000000000003',
      '10000000-0000-0000-0000-000000000002',
      '11000000-0000-0000-0000-000000000003',
      '14000000-0000-0000-0000-000000000005',
      reminder_recurring::public.reminder_type,
      'Range performance check - Unit 101',
      'Verify burners and gas line fittings',
      current_date + 10,
      180,
      'scheduled',
      null
    ),
    (
      '15000000-0000-0000-0000-000000000004',
      '10000000-0000-0000-0000-000000000001',
      '11000000-0000-0000-0000-000000000001',
      '14000000-0000-0000-0000-000000000002',
      'end_of_life',
      'Plan water heater replacement - Unit A',
      'Asset is beyond expected lifecycle window',
      current_date - 20,
      null,
      'completed',
      current_date - 7
    )
  on conflict (id) do update set
    title = excluded.title,
    details = excluded.details,
    due_on = excluded.due_on,
    repeat_interval_days = excluded.repeat_interval_days,
    status = excluded.status,
    completed_on = excluded.completed_on;

  -- Maintenance requests: varied statuses and at least one linked asset.
  insert into public.maintenance_requests (
    id,
    property_id,
    unit_id,
    tenant_user_id,
    related_asset_id,
    title,
    description,
    category,
    urgency,
    status,
    room_location,
    entry_preference,
    tenant_notes,
    landlord_notes
  )
  values
    (
      '16000000-0000-0000-0000-000000000001',
      '10000000-0000-0000-0000-000000000001',
      '11000000-0000-0000-0000-000000000001',
      tenant_a,
      '14000000-0000-0000-0000-000000000001',
      'Furnace making loud noise',
      'Rattling sound started last night when heat turns on.',
      'HVAC',
      'high',
      status_reviewing::public.request_status,
      'Utility closet',
      'coordinate_first',
      'Happens every heating cycle',
      'Potential blower motor issue; inspect warranty first.'
    ),
    (
      '16000000-0000-0000-0000-000000000002',
      '10000000-0000-0000-0000-000000000001',
      '11000000-0000-0000-0000-000000000002',
      tenant_b,
      null,
      'Dishwasher not draining',
      'Standing water remains after run cycle.',
      'Appliance',
      'medium',
      status_new::public.request_status,
      'Kitchen',
      'allow_entry',
      null,
      null
    ),
    (
      '16000000-0000-0000-0000-000000000003',
      '10000000-0000-0000-0000-000000000002',
      '11000000-0000-0000-0000-000000000003',
      tenant_a,
      '14000000-0000-0000-0000-000000000005',
      'Range burner intermittent',
      'Front-right burner cuts out during cooking.',
      'Appliance',
      'low',
      status_quote_requested::public.request_status,
      'Kitchen',
      'coordinate_first',
      'Issue is sporadic',
      'Need contractor quote to compare repair vs replace.'
    ),
    (
      '16000000-0000-0000-0000-000000000004',
      '10000000-0000-0000-0000-000000000001',
      '11000000-0000-0000-0000-000000000001',
      tenant_a,
      '14000000-0000-0000-0000-000000000002',
      'Water heater leak follow-up',
      'Old leak issue appears resolved after replacement planning.',
      'Plumbing',
      'medium',
      status_completed::public.request_status,
      'Basement',
      'allow_entry',
      null,
      'Closed after vendor service.'
    )
  on conflict (id) do update set
    title = excluded.title,
    description = excluded.description,
    urgency = excluded.urgency,
    status = excluded.status,
    related_asset_id = excluded.related_asset_id,
    room_location = excluded.room_location,
    landlord_notes = excluded.landlord_notes;

  -- Ensure one quote packet exists and is tied to request history.
  insert into public.quote_packets (
    id,
    maintenance_request_id,
    landlord_user_id,
    contractor_name,
    contractor_email,
    summary,
    scope_of_work,
    status,
    share_token
  )
  values
    (
      '17000000-0000-0000-0000-000000000001',
      '16000000-0000-0000-0000-000000000003',
      landlord_id,
      'Acme Mechanical',
      'bids@acmemech.example',
      'Range burner intermittent (Kitchen)',
      'Inspect igniter and regulator; provide repair and replacement options.',
      'draft',
      'qp_seed_17000000000000000000000000000001'
    )
  on conflict (id) do update set
    contractor_name = excluded.contractor_name,
    contractor_email = excluded.contractor_email,
    summary = excluded.summary,
    scope_of_work = excluded.scope_of_work,
    status = excluded.status;

  -- Optional quote packet fields (present in later migrations) are updated only if the columns exist.
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'quote_packets' and column_name = 'quote_deadline_on'
  ) then
    update public.quote_packets
    set quote_deadline_on = current_date + 7
    where id = '17000000-0000-0000-0000-000000000001';
  end if;

  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'quote_packets' and column_name = 'access_notes'
  ) then
    update public.quote_packets
    set access_notes = 'Coordinate with tenant for daytime access.'
    where id = '17000000-0000-0000-0000-000000000001';
  end if;

  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'quote_packets' and column_name = 'include_landlord_notes'
  ) then
    update public.quote_packets
    set include_landlord_notes = true
    where id = '17000000-0000-0000-0000-000000000001';
  end if;

  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'quote_packets' and column_name = 'landlord_notes_shared'
  ) then
    update public.quote_packets
    set landlord_notes_shared = 'Need apples-to-apples quote against replacement model.'
    where id = '17000000-0000-0000-0000-000000000001';
  end if;

  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'quote_packets' and column_name = 'included_request_photo_ids'
  ) then
    update public.quote_packets
    set included_request_photo_ids = '{}'::uuid[]
    where id = '17000000-0000-0000-0000-000000000001';
  end if;

  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'quote_packets' and column_name = 'included_asset_file_ids'
  ) then
    update public.quote_packets
    set included_asset_file_ids = '{}'::uuid[]
    where id = '17000000-0000-0000-0000-000000000001';
  end if;

  if synthetic_tenant then
    raise notice 'Seeded with synthetic tenant references. Create real tenant account(s) and re-run for realistic tenant ownership.';
  end if;
end $$;

commit;
