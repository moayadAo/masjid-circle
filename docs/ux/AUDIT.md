# UX audit of the core flows

December 2026, version 1.13 before and 1.14 after (story 17).

**How it was done:** from the code and from pictures of each screen at 360×640 and 412×915, with text at 100% and 130%. Presses are counted, not guessed. Nobody was timed and no real phone was used: that is the usability test in [USABILITY_TEST.md](USABILITY_TEST.md).

## Presses

| Task, from the home screen | Before | After |
| --- | --- | --- |
| Attendance, all 25 present | 29: circle, add, start, 25 marks, save | 3: take attendance, all present, save |
| Attendance, 22 present and 3 absent | 26: the absent ones were already marked | 6: as above, and one press for each absent |
| Open the recitation form for a student | 3: circle, students tab, small icon | 2: «تسميع», the student |
| Pages that follow the last recitation | Look the last one up elsewhere, then type two numbers | 1 |
| See whether today's attendance was taken | 1, then look for the date in a list | 0 |

## What was found

| # | Screen | Finding | Severity | Now |
| --- | --- | --- | --- | --- |
| 1 | Home | Said nothing about today. A large button only opened the circle | High | Today's lesson, the state of its attendance, and two direct buttons |
| 2 | Attendance | Four icons without words; the clock for "excused" looked like "late" | High | Word and icon on every button, a colour for each status |
| 3 | Attendance | Buttons of 40, some closer than a finger | High | 52 high, a quarter of the row each |
| 4 | Attendance | Marking a full circle was one press per student | High | «الكل حاضر», with undo |
| 5 | Attendance | No count of present and absent. The save button covered the last student | Medium | Counts and save in a bar of their own |
| 6 | Students | Pressing a student opened the profile. Reciting, the frequent task, was a small icon | High | The other way round |
| 7 | Recitation | The save button was below the notes, out of sight on a small phone | High | Always in sight |
| 8 | Recitation | The last recitation could not be seen, so ranges overlapped and were refused | High | The last two, and «متابعة من صفحة …» |
| 9 | Recitation, exams | Two different ways to choose the same rating | Low | One, best first |
| 10 | Circle | A quarter of the screen was a picture with a fixed title | Medium | Removed |
| 11 | All | App bars in three colours, buttons in six shapes, spinners drawn in seven places | Medium | One theme, `AppButton`, `core/widgets/states/` |
| 12 | All | An error filled the page in pink, with the same icon for every cause | Medium | Its own words and icon for each kind of failure, and a retry only where it helps |
| 13 | All | Pale grey text below the 4.5 contrast needed to read it, and text of size 11 | Medium | Darker grey, 13 |
| 14 | Circle, profile, scanner, surah picker | Buttons without a name for a screen reader | Medium | Every icon button has one, checked by a test |
| 15 | Recitation, exams | Steppers and tabs lower than 48 | Medium | 48 or more, checked by a test |
| 16 | Examiner's students | The name was cut off at large text, and the only way in was a button lower than 48 | Medium | The full name, and the whole card opens the profile |

Listed in the story and already fixed earlier: points never shown (1.9), the exam form falling back to circle 0 (1.10), no feedback after saving attendance (1.8), the assistant's placeholder home (1.7).

## Left open

| What | Why |
| --- | --- |
| Colours, font and logo of the new identity | The management is choosing the name and the direction. Everything is in `core/design_app/`, so the change is one place |
| Time per task, and what teachers do not understand | Needs the usability test with five teachers |
| With text at 130% on the smallest phone, the ratings are below the fold of the recitation form | Everything above them is needed first; saving stays in sight |
