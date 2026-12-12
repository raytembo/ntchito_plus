# Step 0 setup

Run these from the root of your Flutter project. Package name assumed: `ntchito_plus_app`
(check `name:` in pubspec.yaml; if different, fix the one import in `test/format_test.dart`).

## 1. Copy the files
Copy `lib/`, `test/` and `assets/` from this folder into your project. Replace the default `lib/main.dart`
and delete the default `test/widget_test.dart` (it tests the counter app and will fail).

## 2. Add packages (exactly these, nothing else)
    flutter pub add flutter_riverpod go_router http flutter_secure_storage shared_preferences intl uuid flutter_svg
    flutter pub add --dev flutter_launcher_icons

## 3. pubspec.yaml: assets and fonts
Add under the existing `flutter:` section:

    flutter:
      uses-material-design: true
      assets:
        - assets/logo/
      # Uncomment AFTER you put the four Inter files in assets/fonts/ (a missing file breaks the build):
      # fonts:
      #   - family: Inter
      #     fonts:
      #       - asset: assets/fonts/Inter-Regular.ttf
      #         weight: 400
      #       - asset: assets/fonts/Inter-Medium.ttf
      #         weight: 500
      #       - asset: assets/fonts/Inter-SemiBold.ttf
      #         weight: 600
      #       - asset: assets/fonts/Inter-Bold.ttf
      #         weight: 700

## 4. Android: allow plain http for development
In `android/app/src/main/AndroidManifest.xml`, on the `<application ...>` tag add:

    <!-- DEV ONLY: remove android:usesCleartextTraffic before a release build -->
    android:usesCleartextTraffic="true"

## 5. Logo and fonts (when you have them)
- Put the SVGs in `assets/logo/`: ntchito-wordmark-ink.svg, ntchito-wordmark-white.svg,
  ntchito-symbol-ink.svg, ntchito-symbol-white.svg, ntchito-app-icon.svg
- Put Inter 400/500/600/700 in `assets/fonts/`, uncomment the fonts block above.
- In `lib/core/widgets/nt_logo.dart` set `assetsReady = true`.

## 6. Check it
    dart format .
    flutter analyze
    flutter test
    flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8090
    grep -rn "0xFF" lib      # must list only lib/core/theme/tokens.dart

On the sign-in screen tap "Component demo" to check buttons, input focus, cards, badges and logo
in light and dark mode. Then delete `lib/features/demo/` and the `/demo` route in `lib/core/router.dart`
(and the "Component demo" button in `login_page.dart`).
