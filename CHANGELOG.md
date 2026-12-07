# Changelog

## Form photo reading (8 December 2026)

Changed:

- Screen 15 now takes a photo of a form with Google's document scanner, which finds the page edges and straightens it, or picks one from the gallery
- The photo is read on the phone with ML Kit text recognition. The app finds the boxes it knows from their English words, shows only those, in the order they are on the form, and marks them "Read from the photo, please check"
- Each box has its meaning, an example, read-aloud, an answer field with voice, and a check for the CNIC, mobile and reference number. Name, CNIC and mobile start with the user's profile details
- A last page lists the answers to copy onto the paper form, with a copy button for each
- If no box is found, the screen gives photo tips and offers the usual LESCO boxes
- The photo is deleted straight after reading and never leaves the phone. The privacy text in help says so
- The camera and image_cropper packages were removed, as the scanner replaces them

Limits:

- ML Kit cannot read Urdu, so only boxes printed in English are found
- Handwriting and answers already written on the form are not read
- The scanner needs internet once, the first time, to download its part of Google Play services

## Phase 7: settings, help, delete all data and form guide (7 December 2026)

Added:

- Screen 16: settings for language, read-aloud on or off, voice speed, text size (normal, large, very large), my details, help, and delete all data
- Screen 17: how the app works, what happens to your data, and the notes that the app is not legal advice and is not linked to LESCO, NEPRA or any government body
- "Delete all my data" empties the database, removes the database key from the phone's key store, cancels reminders and deletes the login account (or signs out if Firebase asks for a fresh login)
- Screen 15: a guide to the usual boxes on a LESCO form, each with a meaning, an example and read-aloud

Fixed after a code review:

- Delete all data now also clears shared PDFs from the cache and the answers still held in memory, and keeps the database usable in the same session
- The save button on screen 12 no longer stays locked after an error, and shows a message instead
- Back on the saved page goes home instead of closing the app
- A skipped usual bill no longer leaves an empty amount in the letter
- Changing an answer or a tick drops edited letter paragraphs, so the letter never shows old values

Changed from the plan:

- No photo is taken on screen 15. Reading Urdu forms from a photo needs a paid cloud service, so the screen explains the usual boxes instead and says so
- There is no cloud backup, so no data leaves the phone except the phone number used for login

## Phase 6: submit, records and reminders (7 December 2026)

Added:

- Screen 12: where to hand in the letter, the 3 steps, a button to call the LESCO helpline 118, what to do if there is no answer, and a box for the receipt number
- Screen 20: saved page with the receipt, date, office and reminder date
- Screens 13 and 18: my applications with All, Open and Solved filters, and an empty state
- Screen 14: details, a timeline, status change, the PDF again, and after 14 days a follow-up letter to the XEN
- A phone reminder 14 days after handing in, with an inexact alarm that needs no special permission
- Saved applications are kept in a new encrypted table, and the draft is cleared once saved

## Phase 5: letter, preview and PDF (7 December 2026)

Added:

- A fixed formal Urdu letter to the SDO with the answers placed in it: name, CNIC, mobile, reference number, month, amounts, date and the documents attached
- Screen 11: the letter with a Roman Urdu or English meaning under each paragraph, and every paragraph can be changed or put back
- The PDF is made on the phone from HTML with the Urdu font inside it, A4 size and 2.5 cm margins. It can be saved or printed from the Android print screen, or shared to WhatsApp
- Everything the user typed is escaped before it goes into the HTML

Changed from the plan:

- The problem paragraph uses the user's own words. The Gemini rewrite needs a paid API and waits for Gate B

## Phase 4: voice input (7 December 2026)

Added:

- Screen 08: answer by speaking in Urdu or English, see the words, change them, and say it again
- Screen 19: clear messages when the mic is not allowed, voice typing is not on the phone, the words were not understood or there is no internet
- Spoken Urdu numbers such as "atharah hazaar" become 18000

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
