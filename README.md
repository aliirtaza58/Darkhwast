# Darkhwast

Darkhwast is an Urdu-first Android app that helps people in Pakistan write, check and follow up a complaint about a wrong electricity bill.

Darkhwast is an independent writing aid. It is not a government app and has no link with LESCO, NEPRA or any government body. It does not give legal advice.

## Status

Release 1 has all 20 screens: language choice, phone login, profile, the LESCO bill questions with voice input, the documents list, the check report, the formal Urdu letter and its PDF, where to hand it in, saved applications with reminders and a follow-up letter, settings, help and privacy, delete all data, and a form reader: take a photo of any form, and Gemini lists the boxes it asks for, each explained in simple Urdu, Roman Urdu and English, ready to fill in.

The form reader uses Gemini through Firebase AI Logic on the free plan, with no API key in the app. Turn on AI Logic with the Gemini Developer API in your Firebase project, and add the App Check debug token that a debug build prints to logcat. Form photos are sent to Google to be read, so the app asks people to photograph blank forms only.

Left out because they need a paid cloud account: rewriting the problem in formal Urdu with Gemini, cloud voice, and the Google Play listing.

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
