# Coding standard

The same ideas as the backend and the dashboard: one place per concern, small files, clear names, Arabic for users and English for code. Rules marked **[test]** are enforced by `test/architecture_test.dart`, those marked **[lint]** by `flutter analyze`. The rest is for the reviewer.

## Layers

```
lib/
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

A call goes one way: **page → cubit → service or repository → server or local database**. A page never calls a service. A cubit never touches a widget or `BuildContext`.

## Rules

| # | Rule | Why |
| --- | --- | --- |
| 1 | Services return `Either<Failure, T>` and never throw | The caller cannot forget the error |
| 2 | Show `failure.message`; branch on the type or `errorCode`, never on the text | Texts change |
| 3 | Field errors go under the field, the rest to the banner. A failed save never clears the form | Teachers type standing up, on a phone |
| 4 | Permissions come from `AccessContext` (`can`, `hasFeature`) and default to **no**. Never check a role name **[test]** | The management edits roles |
| 5 | A new screen needs a line in `RouteAccess` | Otherwise any signed-in user can open it |
| 6 | Every save carries a `client_uuid`. Retrying sends the same one | Nothing is stored twice |
| 7 | Points, balances and rankings are shown as the server sent them, never computed | One source of truth |
| 8 | Dates are `yyyy-MM-dd` text in the mosque's time. No UTC conversion | An evening lesson must not move to another day |
| 9 | Every list shows loading, empty, error with a retry, and data | An error must never look like "no students" |
| 10 | Addresses only in `EndPoint` and `AppEnv` **[test]** | Test builds must never reach production |
| 11 | No `print`, `debugPrint` or `log` in features **[test]** | Logs would hold students' names and phones |
| 12 | Colours, sizes and text styles from `core/design_app` | The new identity will change them in one place |
| 13 | `start`/`end`, never `left`/`right`. Arabic text, whole sentences, no error codes on screen | Right-to-left app |
| 14 | No commented-out code. Git remembers it | |
| 15 | A comment says why, not what | |
| 16 | `flutter analyze` reports **zero** issues **[lint]** | A long list hides the real one |

## State

- One cubit per screen or form, with an immutable state.
- New states are one class with a status, or a `sealed` class, so `switch` covers every case.
- After an `await`, check `isClosed` before `emit`, and `context.mounted` before using `context`.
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

`main` is production. `staging` is what the managers test. `V1.2` collects the current release. Work on a branch per story and open the pull request to `V1.2`.
