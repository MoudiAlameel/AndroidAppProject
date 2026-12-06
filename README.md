# TAMAM To Do List App

TAMAM is a simple, clean to-do list app built with Flutter for the Mobile Programming course. It helps users organize their day by creating lists, adding tasks and subtasks, and marking them complete.

## Features
- Splash and welcome screens
- Local sign-in and account creation with input validation
- Account page and sign out confirmation
- Settings with light and dark mode
- Create, rename and delete lists, with an empty list state
- Add tasks and subtasks, set due dates, and track completion
- Search tasks, review progress, and copy a text report

## Run on Android

Use Flutter 3.50, Java 25, and Android SDK 36. The Android build uses Gradle 9.5.0, Android Gradle plugin 9.3.1 and Kotlin 2.4.20. The app supports Android API 24 and later.

```sh
flutter pub get
flutter test
flutter run
```

To build an installable debug APK, run `flutter build apk --debug`. The APK is at `build/app/outputs/flutter-apk/app-debug.apk`.

## Demo

Use the built-in demo account `student@iau.edu` with password `Tamam2026`, or create a local account. Create a course list, add a task and a subtask, and mark the task complete. Open Insights to review progress. Close and reopen TAMAM to check that the task is still saved.
