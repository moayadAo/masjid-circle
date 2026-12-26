# The parents' app

Parents follow the attendance, recitations, exams and points of their children. It only reads.

Story: `tasks/23-parents-app/`. API: folder «12. تطبيق الأهالي» of the Postman collection in the backend repo. Rules: `../docs/STANDARDS.md` and `../docs/TESTING.md`.

```bash
cp env/staging.example.json env/staging.json   # then put the address in it
flutter run --dart-define-from-file=env/staging.json
```

Without a file the app uses **production**.

## How a parent gets in

The mosque prints a link card for a student in the dashboard. The parent scans it with the camera of the phone (`masjidparents://link?code=…`), scans it inside the app, or types the 8 characters. The first card creates the account; later ones add children to it. There is no way to reset a password in the app: the administration gives a new one.

## Before the first release

See [docs/STORE_LISTING.md](docs/STORE_LISTING.md) for the texts and for what is still missing.

## Versions

- **1.0.0**: first version.
