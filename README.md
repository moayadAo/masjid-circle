# Project Overview – Quran Circle Teacher Mobile Application

## Introduction

This project is a mobile application designed specifically for Quran memorization circles inside a mosque.

The primary goal of the application is to simplify the daily work of Quran circle teachers by providing a fast and easy way to:

* Manage attendance
* Record student recitations
* Conduct Juz examinations
* Access student information
* Allow assistant teachers to perform recitation assessments

The application is intended for daily use inside the mosque and must prioritize speed, simplicity, clarity, and ease of use.

The target users are teachers and assistant teachers, many of whom may not be highly technical, therefore every workflow should require the minimum possible number of steps.

The application is Arabic-first and all interfaces must be fully RTL.

The parents' app is in [parents/](parents/README.md).

---

# Release Notes

## Version 1.17.0

* واجهات جديدة: أسطح هادئة، والأخضر لما يُضغط فقط، وعلامة صفحة المصحف بجانب كل تسميع
* التسميع يبدأ من الصفحة التي تلي آخر تسميع للطالب، والملاحظة تظهر عند الحاجة
* التواريخ كما نقولها: اليوم، أمس، الأربعاء 23/12
* المختبِر يبحث بالاسم أو برمز البطاقة من خانة واحدة
* تقارير الحلقة والطالب أوضح: رقم لكل موضوع، وما الذي يتكوّن منه
* How the apps look and why: [docs/DESIGN.md](docs/DESIGN.md)

## Version 1.16.0

Needs the V1.2 server with story 32.

* بعد حفظ الحضور يقول التطبيق متى يصل إشعار الغياب إلى الأهل، ويمكن إرساله الآن أو إيقافه. ولا يلزم المعلم شيء
* تذكير الحضور يفتح تسجيل حضور ذلك اليوم مباشرة
* رسائل إدارة المسجد، والحلقة الجديدة، ونتيجة البلاغ تصل إلى صندوق الإشعارات
* للإشعارات اسم عربي في إعدادات الهاتف وأيقونة، وتظهر فوق الشاشة
* Release builds are signed with the upload key, see [docs/RELEASE.md](docs/RELEASE.md)

## Version 1.15.0

Needs the V1.2 server.

* New app id, `com.alzahraa.masjidteachers`. A test build installed before is another app now: send its waiting work, then remove it
* مظهر داكن يتبع إعداد الهاتف
* ألوان التطبيق هي ألوان لوحة التحكم نفسها، من مصدر واحد
* رسائل التنبيه أوضح للقراءة
* Shared pictures of reports stay light on every phone
* The name, logo and font are unchanged until the management chooses the identity

## Version 1.14.0

Needs the V1.2 server.

* الشاشة الرئيسية تقول ما بقي من عمل اليوم: درس اليوم، وهل أُخذ الحضور، وأزرار مباشرة للحضور والتسميع
* الحضور بأزرار كبيرة عليها أسماؤها، و«الكل حاضر» بلمسة مع إمكان التراجع، والأعداد وزر الحفظ ظاهرة دائمًا
* الضغط على الطالب يفتح التسميع مباشرة، وملفه من أيقونة بجانبه
* نموذج التسميع يعرض آخر ما سمّعه الطالب، ويكمل من بعده بلمسة، وزر الحفظ ظاهر دائمًا
* شكل واحد للأزرار والأشرطة ورسائل الخطأ والشاشات الفارغة في التطبيق كله
* All text and buttons meet the contrast and size guidelines, also for screen readers

## Version 1.13.0

Needs the V1.2 server. Needs iOS 15 or newer.

* صندوق الإشعارات: يعرف الأستاذ عندما يسمّع أحد طلابه أو يُختبر عند غيره، ويفتح الطالب بلمسة
* جرس في الشاشات الرئيسية بعدد غير المقروء، وتحديد الكل كمقروء
* ما حُذف سجله بعد الإشعار يظهر باهتًا ولا يُفتح
* إشعارات على الهاتف نفسه عند إعداد Firebase للنسخة، وتتوقف عند تسجيل الخروج

## Version 1.12.0

Needs the V1.2 server.

* إبلاغ عن مشكلة من قائمة الشاشات الرئيسية، أو مباشرة من رسالة خطأ الخادم، مع صورة للشاشة
* التطبيق يرفق وحده الإصدار ونوع الجهاز والشاشة وآخر خطأ، ويعرضها قبل الإرسال
* دون إنترنت يبقى البلاغ على الجهاز ويُرسل عند عودة الاتصال، وما لم يُرسل لا يضيع
* «بلاغاتي»: رقم كل بلاغ وحالته
* تسجيل الخروج صار داخل قائمة «المزيد» في أعلى الشاشة

## Version 1.11.0

Needs the V1.2 server.

* تقارير الحلقة: الحضور والتسميع والاختبارات والنقاط لليوم أو الأسبوع أو الشهر أو الدورة أو فترة يختارها الأستاذ
* ترتيب الطلاب حسب النقاط أو الحضور أو الصفحات، ومعرفة من لم يسمّع بلمسة واحدة
* تقرير كل طالب عن الفترة نفسها
* مشاركة التقرير كصور
* Dates, marks and percentages keep their order inside Arabic text

## Version 1.10.0

Needs the V1.2 server.

* اختبارات الأوقاف: مجموعة أجزاء بدرجة واسم المختبِر، وتُحفظ دون إنترنت مثل اختبار الجزء
* الأستاذ يرى اختبارات طلابه: تبويب في الحلقة، وقسم في ملف الطالب
* المختبر: تعديل الاختبار وحذفه في الدورة الحالية لمن له الصلاحية، وتصحيح اختبار رفضه الخادم
* تصفية الاختبارات حسب النوع والتقييم والجزء والفترة والترتيب
* اختبارات الأوقاف تظهر في التقرير اليومي
* A failed refresh keeps the list that is on screen
* Errors are shown in full, also with large text

## Version 1.9.0

Needs the V1.2 server.

* رصيد نقاط السنة في قائمة الطلاب وملف الطالب وشاشة التسميع، مع ترتيب القائمة حسب النقاط
* سجل نقاط الطالب: كم، ولماذا، ومن منحها، مع التصفية حسب النوع والتاريخ
* منح مكافأة لطالب أو لعدة طلاب معًا ضمن رصيد الأستاذ للفترة، وسجل ما منحه
* خصم نقاط بسبب واضح وبعد التأكيد، مع إمكان التراجع خلال المدة المسموحة
* If the answer to a reward or a deduction is lost, only the same save can be repeated, so nothing is given twice
* The profile, the student list and the points screens fit small phones with large text

## Version 1.8.0

Needs the V1.2 server with circle names for helpers in `/sync/bootstrap`.

* تسميع نصف صفحة في جزأي عم وتبارك
* تسميع مجموعة آيات من السورة
* تعديل التسميع وحذفه لمن له الصلاحية، ويعمل دون إنترنت
* حلقات المساعدة: الأستاذ المساعد يرى الحلقات التي يساعد فيها ويسجل التسميع لطلابها
* المختبر: البحث بالاسم، والاختبار أو التسميع من القائمة نفسها، وعرض غير النشطين لمن له الصلاحية
* رسالة واضحة عند مسح بطاقة طالب غير نشط أو مؤرشف أو غير مسجل في الدورة
* The app now shows its own font (IBM Plex Sans Arabic). Before, most screens used the phone's font
* Back and forward arrows point the right way in Arabic

## Version 1.7.0

Needs the V1.2 server.

* الحضور والتسميع واختبارات الأجزاء تُحفظ دون إنترنت، وتُرسل وحدها عند عودة الاتصال
* الحلقات والطلاب وآخر أسبوعين من السجلات تُفتح دون إنترنت
* مركز المزامنة: ما ينتظر الإرسال، وما رفضه الخادم مع السبب، وما عدّله شخص آخر لاختيار القيمة الصحيحة
* جلسة الحضور الجديدة تبقى على الجهاز حتى تُحفظ، فلا تظهر الحلقة كلها غائبة أثناء التسجيل
* تسجيل الخروج يعمل دون إنترنت، وينبّه إلى ما لم يُرسل، ويمسح بيانات الطلاب من الجهاز
* The sign-in token moved to the phone's secure storage

## Version 1.6.0

Needs the V1.2 server.

* رسائل أخطاء أوضح: كل خطأ يظهر تحت حقله، ولا يُمسح النموذج عند الفشل
* Screens and buttons follow the permissions set by the management, not the role name
* A refused action (403) no longer signs the user out; an expired session (401) goes to login
* Retrying a save after a lost connection never stores it twice
* Signing in works when there is no active cycle
* If the day's attendance session is already open, the app offers to open it


## Version 1.3.0

* Added new examiner role flow for QR-based student lookup and Juz exam management
* Added paginated student and exam lists for examiner workflows
* Improved recitation form with date selection and new failed rating support
* Added safer date validation for exam and recitation filters
* Improved form reset behavior for Juz exam creation

---

# User Roles

The application contains three different user roles.

## 1. Main Teacher (Circle Teacher)

The main teacher is responsible for a specific Quran circle and has access to:

* Viewing assigned circles
* Taking attendance
* Recording recitations for students
* Viewing student details
* Viewing recitation history
* Conducting Juz exams
* Performing quick recitations outside the circle screen

---

## 2. Assistant Teacher (Recitation Examiner)

The assistant teacher does not manage attendance or circles.

The assistant teacher's responsibility is assessing student recitations and Juz exams.

The assistant teacher can:

* Scan student QR codes
* Search students using student IDs
* View student information
* Record recitations with a new failed rating option
* Conduct Juz exams

The assistant teacher has a much simpler interface than the main teacher.

## 3. Examiner Role

The examiner role is a dedicated workflow for managing students and Juz exams.

The examiner can:

* Browse the mosque student list with pagination
* Scan QR codes to open a student directly
* View a student's Juz exam history with pagination
* Create new Juz exams with a resettable form
* Filter Juz exam lists by date, rating, and part number

---

# Core Business Concept

A mosque contains multiple Quran circles.

Each circle contains:

* A teacher
* Multiple students
* A study cycle or academic season

Teachers interact with students daily in two primary activities:

1. Attendance tracking
2. Quran recitation assessment

The application is built around these two activities.

---

# Main Teacher Workflow

## Step 1: Login

The teacher logs in using:

* Username
* Password

After successful login, the teacher enters the application.

---

## Step 2: View Assigned Circles

The teacher sees all active Quran circles assigned to him.

Each circle displays:

* Circle name
* Academic cycle
* Category
* Number of enrolled students

The teacher selects the circle he is currently teaching.

---

## Step 3: Circle Workspace

After opening a circle, the teacher enters the circle workspace.

The workspace contains two main sections:

### Attendance

For recording daily attendance.

### Recitations

For recording Quran recitations.

---

# Attendance Management

Attendance is recorded daily.

When the attendance screen opens:

* Today's date is automatically selected.
* All students in the circle are displayed.

For every student, the teacher selects one attendance status.

Available statuses:

* Present
* Late
* Absent
* Excused Absence

The interface must allow attendance for an entire circle to be completed in less than one minute.

The teacher saves attendance when finished.

---

# Student Recitations

The second major function of the application is recording recitations.

The teacher opens a student profile and creates a new recitation record.

The application supports three different recitation types.

---

## Recitation Type 1: Pages

The teacher records:

* Starting page
* Ending page

In juz Amma and Tabarak (pages 562 to 604) a range can start or end in the middle of a page.

The application calculates page count automatically.

The teacher then selects:

* Good
* Very Good
* Excellent
* Failed

Optional notes can be added.

---

## Recitation Type 2: Full Surah

The teacher selects a Quran Surah.

The system contains all 114 Surahs.

For each Surah the system stores:

* Arabic name
* Meccan or Medinan
* Number of verses
* Start page
* End page

Only Arabic names should be displayed.

The teacher selects the Surah and then assigns a rating.

---

## Recitation Type 3: Range of Verses

The teacher:

* Selects a Surah
* Chooses starting verse
* Chooses ending verse

Then assigns a rating and optional notes.

---

# Student Information

Teachers can open detailed student profiles.

A student profile includes:

* Full name
* Student code
* Birth date
* School grade
* Father's name
* Mother's name
* Parent phone numbers
* Student phone number (if available)
* Address
* Additional notes

The profile also displays recitation history.

---

# Recitation History

Teachers can review all previous recitations for a student.

Each recitation record contains:

* Date
* Recitation type
* Rating
* Awarded points
* Recitation details

This allows teachers to track student progress over time.

---

# Quick Recitation Mode

The main teacher also has access to a Quick Recitation screen.

This allows recording a recitation without first entering a specific circle.

The experience is identical to the Assistant Teacher workflow.

---

# Assistant Teacher Workflow

The assistant teacher has a simplified experience.

After login, the assistant teacher lands directly on the Recitation screen.

No circle management exists.

No attendance functionality exists.

---

## Student Identification

The assistant teacher can identify students in two ways.

### Method 1: QR Code

The student presents a QR code.

The assistant teacher scans it.

The system automatically loads the student information.

---

### Method 2: Student ID

The assistant teacher manually enters the student code.

The system loads the student profile.

---

## Recitation Assessment

After identifying the student, the assistant teacher records a recitation using the exact same process as the main teacher.

Supported types:

* Pages
* Surah
* Verse Range

The assistant teacher can also assign ratings and notes.

---

# Juz Examinations

The application supports Juz examinations.

A teacher selects a student and records a passed Juz exam.

The teacher chooses:

* Juz Number (1–30)
* Rating
* Notes

The system already contains metadata for every Juz including:

* Juz name
* Start page
* End page
* Starting Surah
* Starting Verse

When a Juz number is selected, its information should appear automatically.

The teacher then completes the evaluation.

---

# Design Goals

The application must be designed around speed and simplicity.

Key design principles:

* Arabic-first
* RTL layout
* Minimal typing
* Large touch targets
* Fast daily workflows
* Simple navigation
* Clear visual hierarchy
* Modern and professional appearance
* Suitable for mosque and educational environments

The application should feel calm, trustworthy, and easy to use, even for users with limited technical experience.

The most important UX objective is reducing the number of taps and decisions required to complete attendance and recitation tasks.

---

# Development

Standards: [code](docs/STANDARDS.md) · [tests](docs/TESTING.md)

```bash
flutter pub get
flutter analyze
flutter test
```

## Test and production builds

The server is chosen when building:

```bash
cp env/staging.example.json env/staging.json   # then write the staging address
flutter run --dart-define-from-file=env/staging.json
flutter build apk --dart-define-from-file=env/staging.json
flutter build apk                              # production
```

### Notifications on the phone (Firebase)

The inbox works without this. To also get notifications on the phone, create one Firebase project and register the apps in it:

1. Android: `com.alzahraa.masjidteachers` and, for staging, `com.alzahraa.masjidteachers.staging`. iPhone: `com.alzahraa.masjidteachers`. The id cannot be changed once the app is in a store.
2. Copy the values from the console's `google-services.json` and `GoogleService-Info.plist` into the `FIREBASE_…` lines of `env/staging.json`. The files themselves are not needed. A production build needs the same lines: `flutter build apk --dart-define-from-file=env/production.json`.
3. iPhone only: upload an APNs key to Firebase, and turn on *Push Notifications* for the Runner target in Xcode.
4. The service-account key goes on the server only (`FIREBASE_CREDENTIALS`). Never put it in the app.

A build without these lines has no push, and everything else works.

On Android a staging build is a separate app named «أثر تجريبي», installed next to the real one, with a «تجريبي» ribbon on every screen. On iPhone it has the ribbon but replaces the real app.

## Where things are

| What | Where |
| --- | --- |
| Which server | `packages/masjid_core/lib/env/app_env.dart` |
| Every request failure, as one type | `packages/masjid_core/lib/error/failure.dart` |
| Reaction to 401 and 403 | `lib/feature/auth/session/session_coordinator.dart` |
| What the user may do | `UserSession.access`, `AccessBuilder` |
| Which screen needs which permission | `lib/routing/route_access.dart` |
| Notifications from Firebase | `packages/masjid_core/lib/push/` |
| No duplicate saves | `packages/masjid_core/lib/network/submission_key.dart` |
