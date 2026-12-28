# Mosque circles apps (Flutter)

Two Arabic, right-to-left apps: `lib/` for Quran-circle teachers and examiners, `parents/` for the students' parents.

- Read `docs/STANDARDS.md` before writing code and `docs/TESTING.md` before writing tests.
- Read `docs/DESIGN.md` before building or changing a screen.
- The API: `docs/MOBILE_APP_GUIDE.md` and `docs/postman/` in the backend repo. Stories: `tasks/<story>/mobile.md`.
- Shared code is in `packages/masjid_core`, helpers for tests in `packages/masjid_test`. Each of them, and `parents/`, is checked on its own.
- Done means: `flutter analyze` reports no issue and `flutter test` passes, in every folder you changed.
- Run against a server: copy `env/staging.example.json` to `env/staging.json`, then `flutter run --dart-define-from-file=env/staging.json`. Without a file the app uses **production**.
- Never commit `env/*.json`, signing keys or Firebase files.
