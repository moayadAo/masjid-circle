# How the apps look

For everyone who adds or changes a screen, in both apps. The values live in `packages/masjid_core/lib/design_app`; this page says when to use which.

A teacher holds the phone in one hand, standing, with children around. So: one thing to do on each screen, few words, nothing decorative, and everything readable at arm's length.

## Colour has a job

| Colour | Means | Never |
| --- | --- | --- |
| `primary` green | It can be pressed, or it is chosen | A title, an icon that does nothing |
| `accent…` gold | The mushaf and points | A button |
| `success…`, `warning…`, `danger…`, `info…` | A state: present, late, absent, excused | Without a word or an icon beside it |
| `foreground` | Titles and what is read | |
| `mutedForeground` | What is around it: dates, names of teachers | Something needed to act |

The page is a soft green grey, and what belongs together lies on one plain white surface. No outlines, shadows or gradients to separate things. The dark look has its own surfaces, not inverted ones. `screens_contrast_test.dart` measures the text of every main screen in both looks.

## Text

| Style | For |
| --- | --- |
| `figure` | The one number a screen is about |
| `headlineMd` | The title of a screen |
| `title` | A part of a screen, a person |
| `row` | The first line of a row |
| `bodyMd` | Sentences and what is typed |
| `caption` | Everything quieter |

## Parts

| Need | Use |
| --- | --- |
| Things that belong together | `AppGroup` with `AppRow`; a long list is `ListStateView(grouped: true)` |
| A title above them | `SectionTitle` |
| One subject of a report | `FigureCard`, with `Fact` for name and value |
| Attendance in numbers | `AttendanceBar` |
| Something was recited | `PageMark`, the small gold page. Nowhere else: it is what people recognise the apps by |
| A state in a word | `StatusChip`, `RatingBadge` |
| A day | `shownDay` / `dayLabel`: «اليوم»، «الأربعاء 23/12». Never `2026-12-23` on a screen |
| A date or note in a form | `DayField`, `NotesField` |

## Fewer presses

- Start a form with the likely answer: the page after the last recitation, today.
- Ask for the rare thing only when it is wanted. A note is a row until someone presses it.
- One search field, not one for each way of searching.
- No question before something that can be undone.

## Before you call it done

Look at the screen itself, at 360 wide with large text and in the dark look: the pictures of `goldens_test.dart`, or a temporary one. Add a new main screen to `mainScreens` in `test/support/screens.dart`, and it is measured for size, labels and contrast.
