# Mosque circles app (Flutter)

Arabic, right-to-left app for Quran-circle teachers and examiners.

- Read `docs/STANDARDS.md` before writing code and `docs/TESTING.md` before writing tests.
- The API: `docs/MOBILE_APP_GUIDE.md` and `docs/postman/` in the backend repo. Stories: `tasks/<story>/mobile.md`.
- Done means: `flutter analyze` reports no issue and `flutter test` passes.
- Run against a server: copy `env/staging.example.json` to `env/staging.json`, then `flutter run --dart-define-from-file=env/staging.json`. Without a file the app uses **production**.
- Never commit `env/*.json`, signing keys or Firebase files.
