# Know Your Spot - Native Flutter App

This folder contains the fully native Flutter mobile app rebuild of your website (`NO WebView`) in:

- `flutter_app/`

## Implemented Scope

- Native Flutter UI for home, auth, dashboard, and admin flows
- Firebase integration with the same project structure (Auth, Firestore, Storage-ready, Functions)
- Riverpod state management
- GoRouter navigation
- Clean folder structure:
  - `lib/core`
  - `lib/features`
  - `lib/services`
  - `lib/models`
  - `lib/widgets`
- Reused Firestore collections and fields from the web app (`users`, `reservations`, `subscriptions`, `queues`, `walletLogs`, `locations`)

## Prerequisites

1. Flutter SDK installed (`flutter --version`)
2. Android Studio / Xcode setup complete
3. Access to Firebase project: `know-your-spot-802d7`

## Install Dependencies

```bash
cd flutter_app
flutter pub get
```

## Firebase Setup (Critical)

### 1) Android

- Place `google-services.json` in:
  - `flutter_app/android/app/google-services.json`

### 2) iOS

- Place `GoogleService-Info.plist` in:
  - `flutter_app/ios/Runner/GoogleService-Info.plist`
 - In Xcode, ensure URL Type contains your `REVERSED_CLIENT_ID` from the same plist (required for Google Sign-In).

### 3) Update Firebase options

The file `lib/firebase_options.dart` includes your web config and placeholders for Android/iOS app IDs.

You should generate correct native options with FlutterFire CLI:

```bash
dart pub global activate flutterfire_cli
flutterfire configure --project=know-your-spot-802d7
```

This updates `lib/firebase_options.dart` with valid Android/iOS `appId` and platform settings.

### 4) Android Gradle Firebase plugin

This project already includes Google Services plugin wiring:

- `android/settings.gradle.kts`:
  - `id(\"com.google.gms.google-services\") version \"4.4.2\" apply false`
- `android/app/build.gradle.kts`:
  - `id(\"com.google.gms.google-services\")`

## Run the App

### Android

```bash
flutter run -d android
```

### iOS

```bash
flutter run -d ios
```

## Useful Commands

```bash
flutter test
flutter analyze
```

Note: `flutter analyze` currently reports lint-level `info` hints (`use_build_context_synchronously`) but no compile errors.

## Architecture Notes

- Firebase access is centralized in `lib/services/*`
- UI/business logic separation:
  - Controllers in `lib/features/*/controllers`
  - Pages in `lib/features/*/pages`
- Routing in `lib/core/routing/app_router.dart`

## Important

- This is a native Flutter app (no embedded website/WebView).
- Firestore data structure was preserved; no schema redesign was introduced.
- Cloud Function callable integration is included for admin actions:
  - `deleteUserFully`
  - `changeUserPassword`
  - `changeUserEmail`
