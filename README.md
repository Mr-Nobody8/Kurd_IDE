# Kurd IDE (100% Offline Mobile Java IDE)
Created by **Muhammed Salah**
Package Name: `com.muhammedsalah.kurdjavaide`

## Project Structure
- `pubspec.yaml`
- `lib/main.dart`
- `lib/engine/lexer.dart`
- `lib/engine/parser.dart`
- `lib/engine/interpreter.dart`
- `lib/ui/editor_screen.dart`
- `lib/ui/console_sheet.dart`

## Build Instructions (Android .apk & iOS .ipa)
```bash
# 1. Create and enter the Flutter project with package name com.muhammedsalah.kurdjavaide
flutter create --org com.muhammedsalah --project-name kurd_java_ide .

# 2. Fetch all offline-capable dependencies from pubspec.yaml
flutter pub get

# 3. Build production Android APK (Release mode, 100% offline engine)
flutter build apk --release

# 4. (Optional) Build split-per-abi APKs for smaller binary size
flutter build apk --split-per-abi --release

# 5. (Optional) Build iOS Release .ipa on macOS
flutter build ipa --release
```
