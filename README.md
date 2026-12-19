# Attendance

Attendance is a cross-platform Flutter application for managing Sunday school attendance, classes, students, and reports.

The app uses Firebase Authentication and Cloud Firestore, supports bilingual English and Arabic interfaces, and works offline with automatic synchronization.

## Screenshots

### Authentication

<table>
  <tr>
    <td width="33%" align="center">
      <strong>Login</strong><br/>
      <img src="screenShots/login_screen.png" alt="Login screen" width="280"/>
    </td>
    <td width="33%" align="center">
      <strong>Registration</strong><br/>
      <img src="screenShots/register_screen.png" alt="Registration screen" width="280"/>
    </td>
    <td width="33%" align="center">
      <strong>Language selection</strong><br/>
      <img src="screenShots/lan_screen.png" alt="Language selection screen" width="280"/>
    </td>
  </tr>
</table>

### Admin features

<table>
  <tr>
    <td width="50%" align="center">
      <strong>Classes</strong><br/>
      <img src="screenShots/class_screen.png" alt="Classes screen" width="280"/>
    </td>
    <td width="50%" align="center">
      <strong>Users</strong><br/>
      <img src="screenShots/users_screen.png" alt="Users screen" width="280"/>
    </td>
  </tr>
  <tr>
    <td align="center">
      <strong>Reports</strong><br/>
      <img src="screenShots/rep_screen.png" alt="Reports screen" width="280"/>
    </td>
    <td align="center">
      <strong>English interface</strong><br/>
      <img src="screenShots/useerEng_screen.png" alt="English users interface" width="280"/>
    </td>
  </tr>
</table>

### Attendance

<table>
  <tr>
    <td width="50%" align="center">
      <strong>Attendance date selection</strong><br/>
      <img src="screenShots/cal_scrreen.png" alt="Attendance date selection" width="280"/>
    </td>
  </tr>
</table>

## Features

| Role | Permissions |
|---|---|
| **Admin** | Create and manage classes, manage users and roles, approve join requests, link student records, take attendance, suspend users, and view reports |
| **Teacher** | View assigned classes, take attendance, manage class students, approve or reject join requests, and request account links |
| **Student** | View personal attendance records and absence rates, and request to join additional classes |
| **Pending** | Select one class and wait for approval; no application permissions are granted before approval |
| **Suspended** | Sign in is blocked with an account suspended screen |

### Application highlights

- English and Arabic localization with runtime language switching.
- Forced app updates through a minimum build number stored in Firestore.
- Offline attendance and data writes with automatic synchronization.
- Offline status notifications and pending-change sync messages.
- Student records that can exist without an account.
- Linking unregistered student records to real student accounts.
- Attendance reports with date-range filtering and absence percentages.
- Responsive admin navigation for users, classes, and reports.
- Firestore-backed roles and account suspension.

## Update Management

The app checks the `config/app` Firestore document before displaying the application content.

```text
config/app
  minBuild: 2
  updateUrl: https://example.com/attendance.apk
```

- `minBuild`: the minimum supported Android build number.
- `updateUrl`: an optional external download URL.
- If the check fails or `minBuild` is missing, the app continues normally.
- If the installed build is lower than `minBuild`, the user sees a forced update screen.

## Tech Stack

- Flutter and Dart
- Firebase Core
- Firebase Authentication
- Cloud Firestore
- Flutter BLoC / Cubit
- GoRouter
- Connectivity Plus
- Package Info Plus
- URL Launcher
- Shared Preferences

## Architecture

The project follows feature-oriented Clean Architecture:

```text
lib/
  app/
    app.dart
  core/
    l10n/
    routes/
    theme/
    update/
    utils/
    widgets/
  features/
    admin/
    attendance/
    auth/
    classes/
    membership/
    reports/
    student/
    splash/
```

Each feature is organized into `data`, `domain`, and `presentation` layers where applicable.

## Firestore Data Model

```text
users/{uid}
  email
  displayName
  phone
  role
  suspended
  hasAccount
  approvedClassId
  createdAt

  attendance/{classId_date}
    classId
    className
    date
    status
    takenBy

  joinRequests/{classId}
    className
    status

classes/{classId}
  name
  teacherIds[]
  studentIds[]
  createdAt

  joinRequests/{studentId}
  linkRequests/{recordId}

attendance/{classId_date}
  classId
  date
  takenBy
  records/{uid}
    present | absent | late

config/app
  minBuild
  updateUrl
```

## Main Workflows

1. A new user registers with a name, phone number, email, and password.
2. The account is created with the `pending` role.
3. The pending user selects one class and submits a join request.
4. The class teacher approves or rejects the request.
5. Approved users become students in the selected class.
6. Teachers record attendance for each class and date.
7. Firestore copies attendance records for teacher reports and individual student views.
8. Admins can view reports, manage users, suspend accounts, and approve account-link requests.

## Offline Behavior

- Firestore persistence keeps local data available on the device.
- Offline writes are queued and synchronized when connectivity returns.
- The app displays an offline banner when the network is unavailable.
- The app displays syncing and all-changes-synced notifications after reconnection.
- Initial authentication and sign-up still require an internet connection.
- Screens should be opened while online at least once before reliable offline use.
- If multiple devices edit the same class attendance document offline, the last synchronized write wins.

## Security

- User roles are stored as lowercase values: `admin`, `teacher`, `student`, or `pending`.
- Admin access is restricted to authorized admin accounts.
- Teachers should only access their assigned classes and related requests.
- Students should only read their own attendance records.
- Pending accounts receive no permissions until approved.
- Account suspension is enforced by the application and must also be enforced in Firebase Security Rules.
- Role changes and account suspension operations must remain admin-controlled.

## Getting Started

### Prerequisites

- Flutter stable SDK
- Dart SDK
- A Firebase project
- Android Studio or VS Code

### Installation

1. Clone the repository:

   ```bash
   git clone https://github.com/Mina8496/attendance.git
   cd attendance
   ```

2. Install dependencies:

   ```bash
   flutter pub get
   ```

3. Configure Firebase:

   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

4. Enable Firebase Authentication with the Email/Password provider.

5. Create the Cloud Firestore database and publish the required security rules.

6. Run the app:

   ```bash
   flutter run
   ```

## Create the First Admin

1. Register a normal account through the app.
2. Open Firebase Console.
3. Navigate to **Firestore Database → users/{uid}**.
4. Set `role` to `admin`.
5. Sign out and sign in again.

Admin accounts are not created through the public registration screen.

## Development

```bash
flutter analyze
flutter test
```

Run the smallest relevant test suite while developing, then run the full suite before merging.

## Assets

Application images and the generated launcher icon assets are located in:

```text
assets/image/
screenShots/
android/app/src/main/res/
```

## Project Screens

- Splash and authentication
- Login and registration
- Pending approval
- Suspended account
- Student home
- Teacher home and attendance
- Class management
- Student and join-request management
- Account-link requests
- Admin users, classes, and reports
- Forced update screen
