# Tech Stack Report - Flutter App (Know Your Spot)

## 1. Programming Languages

| Language | Version | Usage |
|----------|---------|-------|
| **Dart** | 3.9.2 | Main application source code |
| **Kotlin** | 2.3.21 | Android native host |
| **Swift** | *(bundled with Xcode)* | iOS native host |
| **Java** | 11 | Android compile target |
| **C++** | C++17 / C++14 | Windows & Linux runners |
| **HTML / JavaScript** | — | Web platform shell |

## 2. Core Framework

| Framework | Version |
|-----------|---------|
| **Flutter SDK** | **3.35.5** (stable) |
| **Dart SDK** | 3.9.2 |

## 3. Key Packages & Libraries

### State Management & Routing
| Package | Version |
|---------|---------|
| flutter_riverpod | ^2.6.1 |
| go_router | ^14.8.1 |

### Firebase Suite
| Package | Version |
|---------|---------|
| firebase_core | ^3.13.1 |
| firebase_auth | ^5.5.2 |
| cloud_firestore | ^5.6.6 |
| firebase_storage | ^12.4.6 |
| firebase_messaging | ^15.2.6 |
| cloud_functions | ^5.4.0 |
| firebase_database | ^11.3.3 |
| google_sign_in | ^6.3.0 |

### UI / Animation
| Package | Version |
|---------|---------|
| google_maps_flutter | ^2.12.2 |
| flutter_animate | ^4.5.2 |
| cached_network_image | ^3.4.1 |
| flutter_screenutil | ^5.9.3 |
| lottie | ^3.3.2 |
| flutter_svg | ^2.2.0 |
| fl_chart | ^1.0.0 |
| shimmer | ^3.0.0 |

### Utilities
| Package | Version |
|---------|---------|
| google_fonts | ^6.2.1 |
| shared_preferences | ^2.5.3 |
| intl | ^0.20.2 |
| connectivity_plus | ^6.1.4 |
| image_picker | ^1.1.2 |
| http | ^1.2.1 |
| package_info_plus | ^8.0.0 |
| cupertino_icons | ^1.0.8 |

## 4. Build Tools & Programs

| Tool | Version | Purpose |
|------|---------|---------|
| **Flutter CLI** | 3.35.5 | Build & run |
| **Android Studio** | — | Android dev & emulator |
| **Xcode** | — | iOS/macOS builds (macOS only) |
| **Gradle** | 8.9.1 (AGP) | Android build system |
| **Kotlin Plugin** | 2.3.21 | Android host |
| **JDK / Java** | 11 | Android compilation |
| **CMake** | 3.14+ (Win), 3.13+ (Linux) | Desktop builds |
| **Visual Studio** | — | Windows desktop (C++ tools) |
| **Git** | — | Version control |
| **Firebase Console** | — | Backend management |
| **FlutterFire CLI** | — | Firebase config generation |

## 5. Platform Support

| Platform | Status | Native Language |
|----------|--------|----------------|
| Android | ✅ | Kotlin |
| iOS | ✅ | Swift |
| macOS | ✅ (desktop) | Swift |
| Windows | ✅ (desktop) | C++ |
| Linux | ✅ (desktop) | C++ |
| Web | ✅ | HTML/JS/Dart |

## 6. Architecture Overview

- **Pattern:** Feature-first with services layer
- **State Management:** Riverpod (Provider, StreamProvider, ConsumerWidget)
- **Routing:** GoRouter (declarative)
- **Backend:** Firebase (Auth, Firestore, Realtime DB, Storage, Messaging, Cloud Functions)
- **Maps:** Google Maps
- **Localization:** English / Arabic (flutter_localizations)
- **Theming:** Light & Dark modes
