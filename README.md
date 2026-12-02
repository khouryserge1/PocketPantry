# PocketPantry — GIN528 Final Exam

**Name:** [fill in]  
**Student ID:** [fill in]  
**Rule A:** [fill in] days (2 + last digit modulo 5)  
**Rule B:** [fill in] (even penultimate digit = expiry; odd = name)  
**Rule C:** [fill in] (sum of digits modulo 3: 0 price, 1 storage, 2 quantity/unit)

Enter your ID at first launch. Confirm the rules against the submission page and fill in this README. Tests cover all thresholds and both sorts; add an explicit test for your own ID.

## Framework
Flutter / Dart: native mobile UI, cross-platform code, built-in date picker, straightforward testing. SharedPreferences saves JSON on device; HTTP calls Open Food Facts. No backend account required.

## Windows setup
Install Flutter SDK and Android Studio (Android SDK and emulator), then run `flutter doctor`. In this project folder, use PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File .\setup.ps1
flutter test
flutter devices
flutter run
```

The setup script generates Android and iOS platform wrappers, restores the supplied source and configures Android internet permission for release builds. Run it once. Start an Android emulator in Android Studio Device Manager or connect an Android phone with USB debugging enabled before `flutter run`. iOS builds require macOS and Xcode; Windows cannot directly run this Flutter app on your iPhone.

## APK
```powershell
flutter build apk --release
```
APK: `build/app/outputs/flutter-apk/app-release.apk`. Install and verify the APK on an Android device/emulator, including barcode lookup.

## Screenshots
Capture real screenshots of setup, list, add/edit, details and delete dialog after running. Put them in `screenshots/` and insert Markdown image links here. No screenshots are claimed yet.

## Demo checklist
- Enter actual ID; verify rules on submission page.
- Empty list, add with validation errors, valid extra field.
- Lookup 3017624010701 and a nonexistent barcode; test offline error.
- Show all three statuses and sort tie-break. To create an expired item, add an item then edit expiry to yesterday (allowed by specification); alternatively use a date rollover.
- Edit, cancel delete, confirm delete; restart and check persistence.
- Record at most 3 minutes, upload recording and APK with link sharing.
- Public repository with at least five genuine commits spread over exam period; no fabricated history. Submit links before deadline.

## Improvement
Add optional expiry reminder notifications.

## Verification status
Source and 11 tests provided. Flutter SDK is unavailable in the creation environment, so compilation, tests, device behavior, and APK generation must be verified locally. No repository or recording has been created.

## V2 — Fresh Life design
Updated dashboard, search and status filters (default All retains mandatory sorting), use-first tip, food icons, quick dates, normalized barcode lookup and equivalent UPC/EAN retry. Unknown products can be entered manually; previously saved product names can be reused explicitly. No universal barcode coverage is promised. The official Open Food Facts endpoint and required error labels are retained. Browser requests may be blocked by CORS; Android is the target for the demo.

Existing installation: copy lib/main.dart into your existing project, preserving your Android/web folders and pubspec. Run dart format lib, dart fix --apply, flutter analyze, flutter test. Ensure android/app/src/main/AndroidManifest.xml contains INTERNET permission outside the application element for release network access. The updated code targets your current Flutter version (3.47). V2 has not been compiled here.
