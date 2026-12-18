# Swipe Cleaner development guide

Build an Android-only app in Flutter and Dart. Every user workflow must work completely offline, including first launch. Use Java only for required native Android functionality. Keep gallery access behind a small service interface.

Prefer short, beginner-friendly code with descriptive names and ordinary Flutter widgets. Reuse existing SDK capabilities and avoid unnecessary dependencies. Exclude backend services, Firebase and authentication.

Use Google Stitch as the sole design source. Consult design/DESIGN_SOURCES.md before changing UI. Follow docs/BUSINESS_RULES.md for gesture and confirmation behavior. A swipe only records intent. Never permanently delete photos without explicit user confirmation for the reviewed batch and Android approval where required.

Never expose credentials in code, logs, documentation or tool output. Never commit .env files. Obtain user approval before committing or pushing.

After implementation, format changed Dart files with `dart format`, run `flutter analyze`, and run relevant tests with `flutter test`. Check platform-specific media operations on Android with disposable photos.
