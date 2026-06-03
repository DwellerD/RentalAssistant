# RentalAssistant Flutter App

This Flutter app is the cross-platform client for the RentalAssistant MVP.

It reuses the existing Supabase backend, migrations, and seed data from this repository.

## Implemented in this migration pass

- Supabase login and signup
- Profile role routing for landlord and tenant users
- Invite code lookup and invite redemption
- Landlord workspace routes:
	- Dashboard counts
	- Properties list and property creation
	- Requests list
	- Reminders list
	- Inventory list
	- Quote packets list
- Tenant workspace routes:
	- Tenant requests list
	- New tenant request form

## Prerequisites

- Flutter 3.41+
- Dart 3.11+
- Existing Supabase project with migrations already applied

## Environment config

1. Copy the example file:

	 cp config/dev.env.example.json config/dev.env.json

2. Fill in values from your Supabase project.

## Run app

flutter run --dart-define-from-file=config/dev.env.json

## Run on web

flutter run -d chrome --dart-define-from-file=config/dev.env.json

## Notes

- This app intentionally points at the same tables, enums, and policies used by the current MVP.
- Supabase migrations and seeds remain at the repository root under `supabase`.
