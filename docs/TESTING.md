# Testing standard

```bash
flutter analyze     # zero issues
flutter test        # all tests, under a minute
flutter test test/feature/recitation_form_test.dart
```

Both run on every pull request. A pull request with a failing check is not reviewed.

## What to test

| Layer | Test | How |
| --- | --- | --- |
| Models | Reads the server's real answer, including empty values | Fixture |
| Rules (permissions, points shown, dates) | A table of cases: input and expected result | Plain `test` in a loop |
| Service, repository, sync | What is sent, and what each kind of answer becomes | `FakeServer`, in-memory database |
| Cubit | Success, each kind of failure, tapping twice, closing early | Fake service |
| Screen | What the user reads and can press, by permission | `pumpScreen` |
| Main screens | Fit small phones and large text, can be pressed, read and spoken | `screens_layout_test.dart`, `screens_contrast_test.dart`. A new main screen gets a line in `mainScreens` |
| Look of the five core screens | A picture of each state | `goldens_test.dart` |
| Whole flow | Sign in, open, save, sign out | `app_flow_test.dart` |
| Architecture | The rules in `STANDARDS.md` | `architecture_test.dart` |

## Every story needs

1. One test for each acceptance criterion and each test case in the story.
2. The normal path **and** these, where they apply:
   - no connection, and a timeout after the server already saved
   - 401, 403, 422 on a field, 429
   - refused by the server after the form was closed, and changed by someone else meanwhile
   - no active cycle, empty list, inactive student
   - missing permission: the button is hidden and the route is closed
   - tapping save twice
3. For a bug: a test that fails before the fix.

## How to write one

- The name says what the user gets: `'422 shows the field error and keeps every input'`.
- Check the result, not the calls inside. A refactor must not break a test.
- Fixtures are copied from the server's API collection, never invented. When the API changes, copy them again.
- The clock, random ids and waiting times are passed in, so a test never waits and never depends on today.
- Fakes by hand from `test/support/harness.dart`. No mocking package.
- For anything that is saved or listed, use `FakePhone` from `test/support/offline.dart`: a phone with its own database, a server, and `offline = true` to cut the connection.
- In a widget test, wait for database or network work with `during(tester, ...)`, not `tester.runAsync`: work a screen has started never finishes inside `runAsync`.
- A test that hangs is stopped after 30 seconds (`dart_test.yaml`).
- No real network, no order between tests, no `skip`.

## Shared code

`masjid_core` has its own tests: `cd packages/masjid_core && flutter test`. Fake server, fake storage, `settle` and `loadFonts` are in `masjid_test`, so a new app starts with them. So are the rules about the source (`commonRules`).

## The parents' app

`cd parents && flutter test`. Its tests open the whole app (`openApp`) on a `ParentPhone`, with the recorded answers of the server, and press what a parent presses. `screens` in `test/support/screens.dart` lists every screen and the way there; a new one gets a line and is then checked for size, contrast and touch, and drawn.

## Pictures of the core screens

`goldens_test.dart` compares five screens with the pictures in `test/goldens/`. When it fails, look at `test/failures/` first.

- A change you did not mean: fix the code.
- A change you meant: run `flutter test --update-goldens test/goldens_test.dart`, look at every new picture, and commit them with the code. The reviewer sees them in the pull request.
- Every loaded screen also has a picture in the dark look, and `screens_contrast_test.dart` measures both looks.
- `loadFonts()` draws real letters. Without it every letter is a wide box, and a text seems too long when it is not.

## What tests cannot show

These need a person, on a real Android and a real iPhone, with the staging server. Write the result in the pull request:

- Camera scan, choosing a picture, sharing, phone calls, notifications.
- Airplane mode, closing the app during a sync, a weak network.
- The Arabic layout with large text.
