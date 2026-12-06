# Changelog

## Phase 2: login and profile (7 December 2026)

Added:

- Screen 01: choose Urdu, Roman Urdu or English. The choice is saved and can be read aloud
- Screens 02 and 03: phone login with a 6-digit SMS code, a 60-second wait before sending again, and clear messages for a wrong or old code, no internet and too many tries
- Screen 04: profile with name, CNIC, mobile number and city. The CNIC gets its dashes while typing, and Save scrolls to the first mistake
- Encrypted database for settings and the profile. The key is kept in the phone's secure storage
- A "try again" page if the saved data cannot be opened at start
- Crash reports in release builds only, with the error type and code location but never the error text
- Tests for the checks, the encryption, first-time setup and the start error page

Changed from the plan:

- One name is enough at setup, in Roman or Urdu letters. The letter check will ask for the Urdu name later
- Basic read-aloud with the phone's voice came early, from phase 4
- The mic buttons on the name fields wait for phase 4, and the Firestore backup waits for phase 7

## Phase 1: project setup (4 December 2026)

Added:

- Flutter project for Android, package name `com.aliirtaza.darkhwast`
- Theme from the Figma tokens, with bundled Inter and Noto Nastaliq Urdu fonts
- Shared widgets: main, secondary and disabled buttons, speaker button, option card, error card and header
- 18 routes for the 20 screens, as placeholders that can be walked from Welcome to a saved record
- Urdu, Roman Urdu and English text files, with the correct reading direction for each
- All planned packages, and tests for routes and widgets

Changed from the plan:

- English was added as a third app language. The letter itself stays in formal Urdu
- The database uses the encrypted SQLite3MultipleCiphers build, because `sqlcipher_flutter_libs` no longer works
- Firebase Storage is left out, because form photos will never be stored
- `material_ui` and `lucide_icons_flutter` were added for the interface and icons
