# Changelog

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
