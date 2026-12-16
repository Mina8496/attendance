# Attendance — Sunday School Attendance App

A Flutter app for managing attendance in a church Sunday school: many users, four roles, works offline, and runs entirely on the **free Firebase Spark plan** (no Cloud Functions, no Storage).

## Features

| Role | What they can do |
|---|---|
| **Admin** | Creates classes, decides who is a teacher, manages users (roles, details), reviews join and link requests, takes attendance for any class, sees attendance reports |
| **Teacher (خادم)** | Sees only his own classes, takes attendance, approves or rejects students who asked to join his class, adds students who have no account, edits student details, asks the admin to link a student without an account to a real account |
| **Student (مخدوم)** | Sees only his own attendance and absence rate, asks to join more classes |
| **Pending** | Any new account. Zero permissions. Picks one class and waits for approval |

Other highlights:
- **Offline first:** attendance and other changes are saved on the device and sync automatically when the internet returns (an offline banner shows the state).
- **Students without accounts:** teachers can record children who have no phone or email. Later the admin can merge the record into the child's real account (attendance history moves with it).
- **Reports:** per class and date range, with absence percentage per student.
- Animated, consistent UI with a bottom navigation bar for the admin.

## Tech stack

Flutter, Dart 3.8+, `flutter_bloc` (Cubit), `go_router` (splash, login, register, auth gate), Firebase Auth, Cloud Firestore, `rxdart`, `connectivity_plus`.

## Architecture

Clean Architecture per feature (`data` / `domain` / `presentation`). Each page builds its own Cubit and repository. Errors are shown to the user in English through a `SnackBar` that reads `errorMessage` from the state.

```
lib/
  app/                 AttendanceApp (providers, theme, offline banner)
  core/
    routes/            AppRouter (auth gate, splash, register)
    theme/             AppTheme (page transitions, cards, navigation bar)
    utils/             phone.dart, offline_writes.dart
    widgets/           AnimatedAppear, EmptyView/ErrorView/LoadingView, UserAvatar
  features/
    auth/              login, register, pending screen, roles
    admin/             admin shell (Users / Classes / Reports tabs)
    classes/           classes list and class details (admin)
    attendance/        teacher home and attendance page
    student/           student home (attendance + classes)
    reports/           attendance reports (admin)
    membership/        join requests, students without accounts, link requests
```

## Firestore data model

```
users/{uid}                     email, displayName, phone, role, hasAccount, approvedClassId, createdAt
  attendance/{classId_date}     student's own copy (classId, className, date, status, takenBy)
  joinRequests/{classId}        student's copy of a join request

classes/{classId}               name, teacherIds[], studentIds[], createdAt
  joinRequests/{studentId}      class copy of a join request
  linkRequests/{recordId}       teacher's request to merge a no-account student into an account

attendance/{classId_date}       classId, date, takenBy, records{uid: present|absent|late}
```

Key decisions:
- Roles are stored **lowercase** (`admin`, `teacher`, `student`, `pending`). Only the display names are Arabic (`UserRole.label`).
- Class membership lives **only** in the class document (`teacherIds`, `studentIds`).
- One attendance document per class and date (`classId_YYYY-MM-DD`), so saving twice edits the same document. When a teacher saves, the same batch also writes a copy per student, so a student reads only his own records.
- Absence rate = absent / total. Late does **not** count as absent.
- Teachers read their classes with `array-contains` and no `orderBy` (sorted in code), and reports range over document ids, so **no composite indexes are needed**.

## Main flows

1. **Sign up:** anyone can register (phone is required). The new account is `pending`.
2. **Choose a class:** the pending account picks **one** class (confirmation dialog, cannot be changed while waiting).
3. **Approval:** the teacher of that class approves, and the account becomes a student in the class. The admin can approve as student or make the person a **teacher** from the class's join requests.
4. **Students without accounts:** a teacher or admin adds them by name (phone optional). A teacher can request a link to a real account in the same class, and the admin approves the merge.

## Security

Everything is enforced in **`firestore.rules`**, not only in the app: teachers touch only their own classes, students read only their own attendance, new accounts have no permissions, and role changes are admin-only (a teacher can only promote a `pending` account that asked for his class, and only to `student`).

Known trade-offs:
- New accounts can read the class list (names and member ids) so they can choose a class.
- Teachers can read the names and phones of registered students.
- The "one class while pending" limit is enforced in the app (rules cannot count), but cancelling is blocked by the rules.

## Getting started

1. Install Flutter (stable) and clone the repo.
2. Create a Firebase project and enable **Authentication → Email/Password** and **Cloud Firestore**.
3. Connect the app to your project (regenerates `lib/firebase_options.dart`):
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
4. Publish the security rules: paste `firestore.rules` in Firebase Console → Firestore → Rules → Publish.
5. Install and run:
   ```bash
   flutter pub get
   flutter run
   ```
6. **Create the first admin manually.** Register an account in the app, then in Firebase Console → Firestore → `users/{uid}` set `role` to `admin` (lowercase exactly; `Admin` is treated as pending). Admins are never created from the app.

## Development

```bash
flutter analyze
flutter test
```

Every step should finish with a clean `flutter analyze`, passing tests, and a manual check on a device.

## Offline behavior

Firestore keeps a local cache and queues writes. `queueOffline()` (in `core/utils/offline_writes.dart`) stops the UI from waiting forever for the server, and `app.dart` shows an offline banner and a "synced" message. Limits: first sign-in and sign-up need internet, screens must have been opened online once, and if two devices record the same class and day offline, the last one to sync wins.

## Roadmap

- QR check-in (students mark their own attendance, with a code that rotates).
- Rename a class, delete a user, badge with the number of pending requests.