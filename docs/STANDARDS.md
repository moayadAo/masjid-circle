# Coding standard

The same ideas as the backend and the dashboard: one place per concern, small files, clear names, Arabic for users and English for code. Rules marked **[test]** are enforced by `test/architecture_test.dart`, those marked **[lint]** by `flutter analyze`. The rest is for the reviewer.

## Layers

```
packages/
  masjid_core/   what every app here shares: look, widgets, network, errors, lists
  masjid_test/   helpers and source rules for the tests of all of them
parents/         the parents' app: lib/core, lib/feature, lib/routing, lib/shared
lib/             the teachers' app
  core/       used by every feature; knows no feature           [test]
  feature/<name>/
    data/model/        what the server sends, and form inputs
    data/remote/       calls the server
    presentation/cubit/
    presentation/pages/
    widgets/
  routing/    addresses, and which permission each one needs
  shared/     models used by more than one feature
```

Some older features use `data_source/` in place of `data/`. New code uses `data/`.

`lib/core/` holds what only the teachers' app needs, like `local_db/` (tables on the phone) and `sync/` (the queue and the engine that empties it).

`masjid_core` knows no app. What it must ask an app goes through a small interface: `ApiSession` for the token, `CoreScope` for reporting a problem and for the note above old data. Move something there when a second app needs it, not before.

A call goes one way: **page → cubit → service or repository → server or local database**. A page never calls a service. A cubit never touches a widget or `BuildContext`.

### Notifications on the phone

`masjid_core/push/` is the only place that knows Firebase. An app tells it who is signed in (`PushAccount`) and where a pressed notification leads. The text comes from the server; a kind added later opens the inbox or the news. Nobody is asked for permission before signing in.

### The parents' app

The same rules, on a smaller app: apart from the account and what rings, it only reads, and nothing is kept on the phone but the session. So it has no sync, no drafts and no `RouteAccess`.

- `GuardianSession` says who is signed in. The router listens to it, so no page sends anyone to sign-in or away from it. `redirectFor` decides who sees which page, and what a link card opens.
- Everything about a child goes through `ChildrenRepository`. A 404 there means that the child was unlinked: the list loads again and `AppGuard` says so.
- Its saves carry no id made on the phone. After a timeout the form must not simply offer to send again: give `AccountForm` a `timeoutText` that says what to look at first.
- A code may be tried only a few times an hour. What can be checked on the phone is checked before asking (`AccountChecks`).

## Rules

| # | Rule | Why |
| --- | --- | --- |
| 1 | Services return `Either<Failure, T>` and never throw | The caller cannot forget the error |
| 2 | Show `failure.message`; branch on the type or `errorCode`, never on the text | Texts change |
| 3 | Field errors go under the field, the rest to the banner. A failed save never clears the form | Teachers type standing up, on a phone |
| 4 | Permissions come from `AccessContext` (`can`, `hasFeature`) and default to **no**. Never check a role name **[test]** | The management edits roles |
| 5 | A new screen needs a line in `RouteAccess` | Otherwise any signed-in user can open it |
| 6 | Every save carries an id made on the phone. Retrying sends the same one | Nothing is stored twice |
| 7 | Points, balances and rankings are shown as the server sent them, never computed. The one exception is the preview «بعد الخصم», which the server's balance replaces after saving | One source of truth |
| 8 | Dates are `yyyy-MM-dd` text in the mosque's time. No UTC conversion | An evening lesson must not move to another day |
| 9 | Every list shows loading, empty, error with a retry, and data, with the widgets of `masjid_core/widgets/states/`. No other `CircularProgressIndicator` **[test]** | An error must never look like "no students" |
| 10 | Addresses only in `EndPoint` and `AppEnv` **[test]** | Test builds must never reach production |
| 11 | No `print`, `debugPrint` or `log` in features **[test]** | Logs would hold students' names and phones |
| 12 | Colours, sizes and text styles from `masjid_core/design_app` | The new identity will change them in one place |
| 13 | `start`/`end`, never `left`/`right`. Arabic text, whole sentences, no error codes on screen | Right-to-left app |
| 14 | No commented-out code. Git remembers it | |
| 15 | A comment says why, not what | |
| 16 | `flutter analyze` reports **zero** issues **[lint]** | A long list hides the real one |

## Offline

| Data | Where it is read | How it is saved |
| --- | --- | --- |
| Circles, students | The copy on the phone | never |
| Attendance, recitations | The copy at once, then the server's pages | `SyncEngine.save` |
| Juz exams | The server | `SyncEngine.save` |
| Notifications | The server. A push only says that there is something | The server only |
| What parents are told about an absence | The server | The server only: without a connection it goes on by itself |
| Problem reports | The server | `BugReportsRepository`, with a draft in `Drafts` |
| Rewards, deductions, reports, students of other circles | The server only | The server only, with a `SubmissionKey` |

- **`SyncEngine.save` is the only way** an attendance mark, a recitation or a juz exam leaves the phone. It stores the change and queues it in one transaction, then sends it. A second path would lose or double saves.
- Every save ends as one of `SaveApplied`, `SaveQueued`, `SaveRefused` or `SaveConflicted`. Show it with `showSaveOutcome`, so the words are the same everywhere.
- An edit sends every field, with `null` for the ones that are now empty, and the `updated_at` it was based on. When an earlier change to the same record is saved first, the waiting edit moves to that new version.
- `undo` puts back exactly what `write` changed.
- A list extends `PagedListCubit` (server pages) or `LiveListCubit` (only on the phone) and is shown by `ListStateView`. A copy that is shown without a connection says so.
- "Not known yet" is `null`, never an empty list.
- Each user has a database file of their own. It is deleted when they sign out.
- A changed table needs a higher `schemaVersion`, a migration, and a test that opens the old version. Then `dart run build_runner build`, and commit `app_database.g.dart`.

## State

- One cubit per screen or form, with an immutable state.
- New states are one class with a status, or a `sealed` class, so `switch` covers every case.
- After an `await`, check `isClosed` before `emit`, and `context.mounted` before using `context`.
- One thing read from the server (a profile, a budget) is a `RemoteCubit<T>`. It keeps the last data while loading again.
- A form that gives or takes points extends `PointsFormCubit`. When the answer is lost it locks the inputs and allows only the same save again.
- A form keeps what was typed in a draft. The draft says everything that is wrong at once, and turns into the input that is sent (`ExamDraft`, `ExamInput`).
- A failed refresh keeps the items on screen. When the question itself changed, like a search, call `refresh(keep: false)`.
- A form in a bottom sheet opens with `showFormSheet`, which a stray swipe cannot close.
- A `Row` with text in it needs `Expanded` or `Flexible`, or is a `Wrap`: people enlarge the phone's text.
- Finding a student by code goes through `StudentLookupCubit`; a refusal is shown with `showLookupFailure`.
- Icons that point somewhere follow the reading direction by themselves: `arrow_back` leaves a screen, `arrow_forward` enters one.
- A date, mark or percentage inside an Arabic sentence goes through `ltr()`. Without it, `92 / 100` is shown as «100 / 92».
- A refusal in a toast is shown with `showFailure`: when the server broke, it offers to report it.
- A file is sent as an `UploadFile` in a request with `isFormData`.
- A screen has one `AppButton`: what most people came to do. The others are `AppButton.secondary`, or `AppButton.destructive` for taking something away. While it works, pass `loading`.
- What a screen is made of, and what each colour and text style means: [DESIGN.md](DESIGN.md).
- An `IconButton` has a `tooltip` **[test]**. Whatever can be pressed is at least 48 high.
- Colours come from `context.colors`, named by what they are for, never from `Color(0x…)` or `Colors.` **[test]**. That is what makes the dark look work. Text on a tint is its `…Strong`; text on `primary` is `onPrimary`.
- The values are in `theme/tokens.g.dart`, a copy of `design-tokens/dist/tokens.g.dart` in the dashboard. Change them there (`npm run tokens`) and copy the file. A new identity is that copy, the font, and the pictures below.
- App bars, buttons, fields and tabs get their look from `AppTheme`. A screen does not style its own.
- Pictures to share are made by `shareAsImages`.
- Text uses `AppTextStyle`. A font name is written only in `FontApp`.
- `onRefresh` returns the real future. Never a fake delay.

## Names

| Thing | Example |
| --- | --- |
| File | `recitation_form_cubit.dart` |
| Server answer | `RecitationModel.fromJson` |
| What the user entered | `RecitationInput.toJson` |
| Action in a cubit | a verb: `submit`, `loadMore` |
| Yes/no | `isLocked`, `canSubmit`, `hasNextPage` |

## Adding a feature

1. Read the story in `tasks/` and the screen in the mobile guide.
2. Copy the server's example answer to `test/fixtures/`, then write the model from it.
3. Service or repository, registered in `core/di/`.
4. Cubit, with its tests.
5. Page, with loading, empty, error and data.
6. Route and its permission in `RouteAccess`.
7. Release note in `README.md`.

## Branches

`main` is production. `staging` is what the managers test. `V1.2` collects the current release. Work on a branch per story and open the pull request to `staging`.

## A new identity

Waiting for the management's choice of name and direction. When it is there:

1. Copy the new `tokens.g.dart` from the dashboard into `packages/masjid_core/lib/design_app/theme/`.
2. Put the font's files in `packages/masjid_core/assets/fonts/`, declare them in its `pubspec.yaml`, and name the family in `font_app.dart`.
3. Replace the files in `assets/logo/`, then run `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`.
4. Change the name: `appLabel` in `android/app/build.gradle.kts`, `CFBundleDisplayName` and `CFBundleName` in `ios/Runner/Info.plist`, and the splash and login screens.
5. Run the tests. `screens_contrast_test.dart` says which new colour cannot be read. Then make the pictures again (docs/TESTING.md) and look at each one.
