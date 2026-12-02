# Counseling Appointment Queue

A Flutter app and Express/MySQL API for student counseling appointments.

## Account roles

- Students can register in the app and request appointments.
- Counselors can create intake staff accounts from **Manage accounts**.
- Administrators can create counselors and assign an **Academic**, **Personal**, or **Career** counseling field.
- Public registration always creates a student account. Privileged accounts can only be created by an authenticated user with the required role.

## Backend setup

1. Configure `backend/.env` from `backend/.env.example`. Set a strong `JWT_SECRET`, database credentials, and an `ADMIN_SEED_PASSWORD` of at least 12 characters.
2. Initialize the database using `backend/docs/schema.sql`. For an existing installation, run `npm run migrate:account-roles` from `backend` before starting the API or seeding accounts.
3. Run `node scripts/seed.js` from `backend` to create the development accounts. The admin username is `admin1`; its password is the configured `ADMIN_SEED_PASSWORD`. Other seeded demo accounts use `password123`.
4. Start the API with `npm start` from `backend`.

The seeded demo passwords are for local development only; change them before using a deployed environment.

## Flutter app

Run `flutter pub get` and then `flutter run`. Configure the API base URL in `lib/config/app_config.dart` for your environment.
