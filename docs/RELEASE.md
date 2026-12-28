# Releasing to Google Play

Both apps, `.` and `parents/`, are released the same way. The iPhone comes later.

## Once: the upload key

One key signs both apps. Play signs again with its own key, so a lost upload key can be replaced, but only by asking Google.

```bash
keytool -genkey -v -keystore ~/keys/masjid-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then `android/key.properties` and `parents/android/key.properties`, which Git ignores:

```properties
storeFile=/Users/you/keys/masjid-upload.jks
storePassword=…
keyAlias=upload
keyPassword=…
```

Keep the file and its passwords in two places outside this computer. Never commit or send them.

## Once: Firebase

In one Firebase project add an Android app for each id, `com.alzahraa.masjidteachers` and `com.alzahraa.masjidparents`, and for test builds the same with `.staging`. Copy the four `FIREBASE_…` values of each into its `env/*.json`. Without them the app works, but no phone rings.

## Every release

1. Raise `version` in `pubspec.yaml`. The number after `+` must be higher than any uploaded before.
2. Write the release note in `README.md`.
3. Build, in the folder of the app:

   ```bash
   flutter build appbundle --release --dart-define-from-file=env/production.json
   ```

4. Upload `build/app/outputs/bundle/release/app-release.aab` to the internal test first. New personal developer accounts must run a closed test before production; an organisation's account need not.
5. On a real phone: sign in, press a notification while the app is closed, scan a card, call a student's home.

`tool/check_apk.py` runs on every pull request. It fails for an old target SDK, native code that does not load on phones with 16 KB pages, and permissions that Play asks to explain.

## What the store page needs

The texts and the answers for the *Data safety* form are in `docs/STORE_LISTING.md` and `parents/docs/STORE_LISTING.md`. The server gives the rest:

| Asked for | Where |
| --- | --- |
| Privacy policy | `/privacy/teachers`, `/privacy/parents` |
| Deleting an account without the app | `/account/delete` |
| Accounts for the reviewer | `php artisan store:review-accounts` on the server |

Set `LEGAL_CONTACT_EMAIL` on the server first: a policy without a contact is refused.
