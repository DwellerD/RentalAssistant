# RentalAssistant

RentalAssistant is a Flutter-based landlord and tenant maintenance MVP backed by Supabase.

The repo now contains:

- Flutter client app in `flutter_app`
- Supabase migrations and seed data in `supabase`

## MVP support

- Landlord and tenant auth with Supabase
- Role-based app entry paths
- Tenant invite code lookup and redemption
- Landlord dashboard, properties, requests, reminders, inventory, and quote list pages
- Tenant request list and tenant new request form

## Not yet fully ported

- Complete feature parity for all legacy web workflow details
- Full file upload UX parity for every flow
- Full quote packet detail editing parity
- Background jobs and notifications

## Prerequisites

- Flutter 3.41+
- Dart 3.11+
- Supabase project

## Supabase setup

1. Create Supabase project.
2. Enable email auth in Supabase Authentication settings.
3. Apply migrations in order from `supabase/migrations`.
4. Run seed script `supabase/seeds/20260603_prompt14_mvp_test_data.sql`.

## Flutter configuration

```bash
cd flutter_app
cp config/dev.env.example.json config/dev.env.json
```

Set values in `flutter_app/config/dev.env.json`:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `APP_URL`
- `SUPABASE_REQUEST_PHOTOS_BUCKET`
- `SUPABASE_ASSET_FILES_BUCKET`

## Run

```bash
cd flutter_app
flutter run --dart-define-from-file=config/dev.env.json
```

For web:

```bash
cd flutter_app
flutter run -d chrome --dart-define-from-file=config/dev.env.json
```

## Validation commands

```bash
cd flutter_app
flutter analyze
flutter test
flutter build web --dart-define-from-file=config/dev.env.json
```
