# Darkhwast

Darkhwast is an Urdu-first Android app that helps people in Pakistan write, check and follow up a complaint about a wrong electricity bill. It is a course project for CS3014 Applied HCI by Ali Irtaza (24P-0607).

Darkhwast is an independent writing aid. It is not a government app and has no link with LESCO, NEPRA or any government body. It does not give legal advice.

## Status

Phases 1 to 3 of 8 are in place: language choice, phone login, profile, and the LESCO bill questions, documents list and check report. Screens from 08 and 11 on are placeholders until their phase is built. See `CHANGELOG.md`.

## What you need

- Flutter 3.50.1 (stable)
- JDK 17
- Android SDK command-line tools, with the licences accepted
- An Android phone with Android 7.0 or later and USB debugging turned on
- Your own Firebase project with Phone sign-in turned on. Put its `google-services.json` in `android/app/`. The app does not build without it

## Run the app

```
flutter pub get
flutter run
```

`flutter pub get` also makes the language files in `lib/l10n` from the `.arb` files. After changing a `.arb` file, run `flutter gen-l10n`. After changing a database table in `lib/data/database.dart`, run `dart run build_runner build`.

## Check and build

```
flutter analyze
flutter test
flutter build apk --debug
```

The APK is saved in `build/app/outputs/flutter-apk/`.

## Folders

| Path | What is in it |
|---|---|
| `lib/theme.dart` | Colours, spacing and text sizes from the Figma design |
| `lib/router.dart` | One route per screen |
| `lib/widgets` | Shared buttons and cards |
| `lib/screens` | App screens |
| `lib/data` | Encrypted database for settings, the profile and unfinished applications |
| `assets/workflows` | One JSON file per application type, with its questions and documents |
| `lib/workflow.dart`, `lib/check.dart` | Reads the JSON file, and checks an application before the PDF |
| `lib/services` | Phone login and read-aloud |
| `lib/l10n` | Urdu, Roman Urdu and English text |
| `test` | Tests |

## Secrets

Keystores, `key.properties`, `google-services.json`, service account files and `.env` files are ignored by git and must never be committed.

## Licences

The Inter and Noto Nastaliq Urdu fonts use the SIL Open Font License. The licence texts are in `assets/fonts`. The icons are from Lucide (ISC licence).
