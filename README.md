# Darkhwast

Darkhwast (درخواست, "application") is an Urdu-first Android app that helps people with limited reading deal with formal paperwork in Pakistan. It does two things:

1. **Complaint about a wrong electricity bill.** It asks simple questions, checks the answers, writes a formal Urdu complaint letter to LESCO as a PDF, and reminds the user to follow it up.
2. **Understand any paper form.** The user takes a photo of a form. The app explains each box in simple Urdu, Roman Urdu or English, helps fill it in by typing or voice, and gives back a clean typed copy of the filled form to save as a PDF or share on WhatsApp.

Darkhwast is an independent drafting aid. It is not a government app and has no link with LESCO, NEPRA or any government body. It does not give legal advice.

## The problem

To complain about a wrong bill, a person needs a formal Urdu letter addressed to the right officer, the right documents and a receipt. Many people cannot write this, so they pay a petition writer or visit the office again and again, and then lose track of the complaint. The same thing happens with government forms written in English or difficult Urdu.

The app was designed around one persona: Imran, 36, a shopkeeper who studied up to Matric. He reads Roman Urdu, prefers WhatsApp voice notes to typing, and his bill came for Rs 18,000 when it is usually Rs 6,000.

## Screenshots

### Language and home

| Choose a language | Home (English) | Home (Urdu) |
|---|---|---|
| ![Language choice](docs/screenshots/01-language.png) | ![Home in English](docs/screenshots/02-home-english.png) | ![Home in Urdu](docs/screenshots/03-home-urdu.png) |

### Bill complaint

| A question, with a drawing of the bill | Check report with fix buttons | Formal Urdu letter and PDF |
|---|---|---|
| ![Question in Urdu](docs/screenshots/05-question-urdu.png) | ![Check report](docs/screenshots/06-check-report.png) | ![Letter preview](docs/screenshots/07-letter.png) |

### Understand a form

| Start | Each box explained | Check your answers | Typed copy of the form |
|---|---|---|---|
| ![Scan start](docs/screenshots/20-scan-start.png) | ![A box explained](docs/screenshots/21-scan-box.png) | ![Check answers](docs/screenshots/22-scan-check.png) | ![Typed copy](docs/screenshots/23-scan-typed-copy.png) |

## How it works

### Bill complaint

1. **Answer.** Short questions, one per screen, in simple words. A drawing shows where the reference number is on the bill, and "Not sure / Later" lets the user skip a question.
2. **Speak.** Every text question can be answered by voice. Spoken numbers like "atharah hazaar" become 18000.
3. **Check.** The check report lists every problem first, each with a "Fix it" button. The PDF stays locked until all problems are fixed.
4. **Letter.** The app builds a formal Urdu letter from a tested template and the user's own words, shows its meaning in simple words, and saves it as a PDF, even offline.
5. **Follow up.** The complaint is saved with reminders and a one-tap call to the LESCO helpline 118. After 14 days without a reply, the app writes a follow-up letter to the next officer.

### Understand a form

1. The user takes a photo of a blank form with the phone's document scanner.
2. Google Gemini reads the photo and returns the form's name, its purpose, every box it asks for (with a short explanation and an example in three languages) and the order of its headings, text and boxes.
3. The app goes through the boxes one by one, with the explanation shown right above the answer. Name, CNIC and mobile number are filled in from the user's profile. CNIC, phone, number and date boxes only accept the right format, and dates are picked from a calendar.
4. The user checks all answers on one page and can tap any answer to change it.
5. The app redraws the same form as a clean typed copy with each answer in its box, ready to save as a PDF or share on WhatsApp for printing.

Every explanation is marked as a computer explanation to check, and a box that is not on the user's form can be removed.

## Design process

The design was built step by step, each step based on the one before it:

1. Concept: persona, scenario and ten features in four modules.
2. Paper prototype: ten hand-drawn screens for the whole journey.
3. Think-aloud study: five participants, five tasks, six findings. These were sample sessions; a test with real users is the next step.
4. Redesign of the three weakest screens.
5. Figma: 20 high-fidelity screens, a design system and a clickable prototype.
6. The Android app.

| Finding | What users struggled with | What the app does now |
|---|---|---|
| F1 | Text-only home buttons, no read-aloud, no Urdu script | Icon cards with a hint, a speaker button on every screen, three languages |
| F2 | Could not find the reference number, and could not skip | A drawing of the bill, and a "Not sure / Later" button |
| F3 | Errors mixed with passed items, a tiny fix link | Errors first, each with a big fix button, and the PDF locked until all are fixed |
| F4 | Unclear status words | Plain words such as "waiting for LESCO's reply", with a timeline |
| F5 | Wanted to call the office with one tap | A button that calls the helpline 118 |
| F6 | Voice was liked most, but typing must stay | Voice on every text question, and typing always works |

## Accessibility and privacy

- Urdu, Roman Urdu and English, switchable at any time.
- A read-aloud button on every screen, adjustable text size, touch targets of at least 44 px, and orange instead of red for errors.
- The database on the phone is encrypted.
- Voice is turned into text and never saved.
- Form photos are sent to Gemini only to be read and are deleted from the phone straight away. The app asks people to photograph blank forms only, not ID cards.
- No names, CNIC numbers, phone numbers or complaint text in logs.
- "Delete all my data" removes everything on the phone, in the cloud and the account.

## Built with

- Flutter (Android), Riverpod and go_router
- Drift with an encrypted SQLite database
- Firebase phone sign-in
- On-device speech to text and text to speech
- PDF made on the phone from HTML, with the Noto Nastaliq Urdu font embedded
- Google ML Kit document scanner
- Gemini through Firebase AI Logic, with App Check and no API key in the app
- 103 automated tests

Left out because they need paid services: rewriting the problem in formal Urdu with AI, cloud voice, and a Google Play listing.

## What you need

- Flutter 3.50.1 (stable)
- JDK 17
- Android SDK command-line tools, with the licences accepted
- An Android phone with Android 7.0 or later and USB debugging turned on
- Your own Firebase project with Phone sign-in turned on. Put its `google-services.json` in `android/app/`. The app does not build without it
- For the form reader: turn on AI Logic with the Gemini Developer API in the Firebase project, and register the App Check debug token that a debug build prints to logcat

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
| `lib/screens` | App screens |
| `lib/widgets` | Shared buttons, cards and fields |
| `lib/services` | Phone login, voice, read-aloud, PDF, reminders and the form reader |
| `lib/data` | Encrypted database for settings, the profile, drafts and saved applications |
| `lib/workflow.dart`, `lib/check.dart` | Reads an application type and checks the answers before the PDF |
| `lib/letter.dart`, `lib/filled_form.dart` | The Urdu letter and the typed copy of a scanned form |
| `assets/workflows` | One JSON file per application type, with its questions and documents |
| `lib/l10n` | Urdu, Roman Urdu and English text |
| `lib/theme.dart` | Colours, spacing and text sizes from the Figma design |
| `docs/screenshots` | Screenshots used in this file |
| `test` | Tests |

New complaint types are new JSON files in `assets/workflows`, not new code.

## Secrets

Keystores, `key.properties`, `google-services.json`, service account files and `.env` files are ignored by git and must never be committed.

## Licences

The Inter and Noto Nastaliq Urdu fonts use the SIL Open Font License. The licence texts are in `assets/fonts`. The icons are from Lucide (ISC licence).
