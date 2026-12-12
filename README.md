# TAMAM

![TAMAM banner](assets/banner.png)

TAMAM is a to-do app we built in Flutter for our Mobile Programming course. You make lists (University, Personal, Shopping, whatever you need), put tasks in them, break bigger tasks into subtasks, and tick things off as you go. Everything is saved on the phone in SQLite, so it works offline and nothing leaves the device.

## What it does

- Sign up and sign in with a local account (passwords are hashed, never stored as plain text)
- Create, rename, recolor and delete lists. Deleting a list moves its tasks to Inbox instead of throwing them away
- Add tasks with notes, a due date and time, a priority and a checklist of subtasks
- A Today screen with your day's progress, a week strip and a warning when something is overdue
- Search across all your tasks, see what you've finished, and check the Insights tab for a quick summary
- Copy a plain-text report of everything
- Light and dark mode

## Running it

You'll need Flutter 3.50, Java 25 and Android SDK 36. The Android side uses Gradle 9.5.0, Android Gradle plugin 9.3.1 and Kotlin 2.4.20, and the app runs on Android 7.0 (API 24) or newer.

```sh
flutter pub get
flutter test
flutter run
```

If you want an APK to install on a phone, run `flutter build apk --debug`. You'll find it in `build/app/outputs/flutter-apk/app-debug.apk`.

## Trying it out

The first time the app starts, it creates a demo account so there's something to look at:

- Email: `student@iau.edu`
- Password: `Tamam2026`

It comes with a few days' worth of sample tasks, including a couple of overdue ones. You can also just sign up with your own email. A good quick test is to make a list for one of your courses, add a task with a subtask, mark it done, then check Insights. Close the app and open it again and your task should still be there.

## Finding your way around the code

The code is split into layers, and each one only talks to the one under it:

```
screens/  ->  services/  ->  database/  ->  SQLite (tamam.db)
```

Screens draw the UI and call services. Services know who's signed in and keep the app's shared state up to date. The database folder is the only place that writes SQL.

Here's what lives where in `lib/`:

- `main.dart` starts the app and connects each route name from `routes.dart` to its screen.
- `app_state.dart` holds the things several screens need to share: the signed-in user, their lists, the theme and the current tab. Each one is a `ValueNotifier`, so any screen watching it rebuilds when it changes.
- `models/` has one small class per table: `User`, `TaskList`, `Task` and `Subtask`.
- `database/` has `DatabaseHelper` with all the SQL, `SessionManager` for the few settings kept in SharedPreferences, `PasswordUtils` for hashing passwords, `DbDates` for date formats, and the demo account's sample data.
- `services/` has `AuthService`, `ListService`, `TaskService` and `SettingsService`. Screens go through these instead of touching the database directly. After any change they reload the lists, which is what keeps every screen in sync.
- `screens/` has one file per screen.
- `widgets/` has the reusable bits: cards, buttons, dialogs, the task row, the bottom bar and the list sheets.
- `theme/` has the colors and the light and dark themes.

To see how it fits together, follow what happens when you tick a task. The tick calls `toggleTaskWithPrompt` in `widgets/task_tile.dart`. That calls `TaskService.completeTask`, which runs `DatabaseHelper.setTaskCompleted` and then reloads `AppState.lists`. The Today, Lists and Insights screens are all listening to `AppState.lists`, so they update on their own.
