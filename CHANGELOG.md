# Changelog

## Phase 3: questions, documents and check report (7 December 2026)

Added:

- The LESCO wrong bill application is read from `assets/workflows/lesco_wrong_bill.json`, not written into the screens
- Screen 05: home with the language switch, and a card to continue an unfinished application or delete it
- Screen 06: list of application types with search. Only the LESCO bill works, the others say "coming soon"
- Screen 07: one question per page, with a drawn bill showing where the reference number is, a month list, Yes and No cards, and "Not sure / Later"
- Screen 09: documents to bring, marked Required, If you have it or Helpful, with the source and date it was last checked
- Screen 10: check report with every rule from plan section 5.6. Each error has a "Fix it" button that opens the right question and comes back. The PDF button stays locked until nothing is left to fix
- Every answer and tick is saved at once in the encrypted database, so the app opens at the same question after a restart
- Checks for the reference number, amounts and bill month, with tests

Changed from the plan:

- Texts in the workflow file have Urdu, Roman Urdu and English versions
- The documents list says "Also confirm with LESCO" instead of "As per LESCO guidance", because no official list was found
- The voice button on questions waits for phase 4, and the Templates card on home was left out, because the one workflow already works without internet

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
