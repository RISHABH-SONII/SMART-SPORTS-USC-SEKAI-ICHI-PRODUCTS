<<<<<<< HEAD
# SmartSports-USC-SEKAI-ICHI-PRODUCTS-
A multi-role Flutter sports management application featuring court bookings, club management, coach services, event management, payments, and real-time updates with Clean Architecture.
=======
<div align="center">

<img src="assets/images/logo_round.png" alt="Smart Sports" width="140" />

# 🏆 Smart Sports — Flutter Application

**Multi-Role Sports Ecosystem & Facility Management Platform**

[![Flutter](https://img.shields.io/badge/Flutter-3.35.0%20(FVM)-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-%5E3.8.1-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![State%20Management](https://img.shields.io/badge/State%20Management-Riverpod-00A8E8)](https://riverpod.dev)
[![Router](https://img.shields.io/badge/Routing-GoRouter-6C63FF)](https://pub.dev/packages/go_router)
[![Android](https://img.shields.io/badge/Android-Min%20SDK%2021%20%7C%20Target%2036-3DDC84?logo=android&logoColor=white)](https://developer.android.com)

A comprehensive, multi-platform Flutter application built to unify players, coaches, sports clubs, corporate organizations, merchandisers, and freelance service providers in a single role-based sports ecosystem.

</div>

---

## 📋 Project Overview

**Smart Sports** (`Sakiichi - Mirai Team Project`) streamlines sports facility discovery, court reservations, coaching sessions, tournament/event management, equipment commerce, and sponsorship workflows. Rather than maintaining separate apps for each participant in the sports industry, it provides **role-based access control (RBAC)** across **6 distinct user roles**, dynamically adapting navigation, dashboards, and permissions per account type.

---

## ✨ Key Features

- **Role-Based Access Control (RBAC) — 6 User Roles**
  - **Member**: Court booking management, nearby club discovery, event subscriptions, referrals, and personal activity/transactions.
  - **Club**: Court & schedule management (`lib/courts/`), booking calendar, equipment orders, member management, events, and sponsorships.
  - **Coach**: Personal booking management, nearby club map integration, event/coaching participation, orders, and fee/financial management.
  - **Corporate**: Employee/user management, club bookings, events, sponsorships, referrals, and billing/transactions.
  - **Merchandiser**: Product inventory, order fulfillment, sponsorships, and delivery/transaction tracking.
  - **Freelancer**: Service request management, event/tournament workflows, membership plans, and payment processing.
- **Interactive Court Booking & Slot Management**
  - Real-time slot availability, general/privilege/repeated/customized slot selection, reservation countdown timers (`ReservationTimerManager`), and booking checkout reviews.
- **Maps & Location Services**
  - Interactive club and court discovery powered by `google_maps_flutter`, `geolocator`, and `geocoding`, with custom map info windows and distance filtering.
- **Payments & Stripe Connect Onboarding**
  - In-app payment processing via `flutter_stripe` and Stripe Connect onboarding via `webview_flutter`, plus downloadable Stripe onboarding manuals and PDF viewing (`syncfusion_flutter_pdfviewer`).
- **Push Notifications & Deep Linking**
  - Real-time alerts via Firebase Cloud Messaging (`firebase_messaging`) and `flutter_local_notifications`, with universal/deep link routing (`app_links` + `go_router`).
- **Multi-Environment Flavors**
  - Dedicated entry points for `dev`, `staging`, and `prod` environments (`main_dev.dart`, `main_staging.dart`, `main_prod.dart`).

---

## 🏗️ Architecture & Project Structure

The codebase follows a **feature-first modular architecture** with **Riverpod** for state management and **GoRouter** for declarative, role-aware navigation. Each feature module separates data (`models`, `repository`), state (`providers`, `controllers`, `services`), and presentation (`screens`, `widgets`).

```text
lib/
├── main.dart                     # Default app entry point, Firebase & Stripe init
├── main_dev.dart                 # Development flavor entry point
├── main_staging.dart             # Staging flavor entry point
├── main_prod.dart                # Production flavor entry point
├── app.dart                      # App shell configuration
├── auth/                         # Authentication, registration routers & password flows
├── bookings/                     # Court bookings, slot selection, timers & Stripe checkout
├── clubs/                        # Club listings, details, coaches & favorite toggling
├── common/                       # Shared models, repositories & common dialogs/widgets
├── core/                         # App config, API/network client (Dio), routes, services & theme
├── courts/                       # Court listings & recurring schedule management
├── dashboard/                    # Role-aware dashboard widgets, providers & repositories
├── events/                       # Events & tournaments creation, listing & registration
├── onboarding/                   # Landing & onboarding screens, nearby clubs & equipment previews
├── profile/                      # Role-specific profile pages, financial data & Stripe manuals
├── role_specific/                # Dedicated modules for Club, Coach, Corporate, Freelancer, Member & Merchandiser
├── shared/                       # Cross-role navigation sidebar, notifications, settings & legal screens
└── theme/                        # Color palette, dimensions, text styles & ThemeData
```

---

## 🛠️ Tech Stack & Dependencies

| Category | Packages / Technologies |
| :--- | :--- |
| **Framework & SDK** | Flutter `3.35.0` (managed via `.fvmrc`), Dart `^3.8.1` |
| **State Management** | `flutter_riverpod` (`^3.0.3`), `riverpod_annotation` (`^3.0.3`), `riverpod_generator` |
| **Navigation & Links** | `go_router` (`^17.0.0`), `app_links` (`^6.3.2`) |
| **Networking & Serialization** | `dio` (`^5.9.2`), `http` (`^1.1.0`), `json_annotation` (`^4.9.0`), `json_serializable` |
| **Payments** | `flutter_stripe` (`^12.1.1`), `webview_flutter` (`^4.8.0`) |
| **Maps & Location** | `google_maps_flutter` (`^2.10.0`), `geolocator` (`^13.0.1`), `geocoding` (`^3.0.0`) |
| **Firebase & Notifications** | `firebase_core` (`^4.11.0`), `firebase_messaging` (`^16.4.1`), `flutter_local_notifications` (`^17.2.1`) |
| **Local Storage & Files** | `shared_preferences` (`^2.2.2`), `background_downloader` (`^8.5.1`), `path_provider`, `file_picker`, `image_picker` |
| **UI, Fonts & PDF** | `flutter_screenutil` (`^5.9.3`), `google_fonts` (`^6.2.1`), `animate_do`, `shimmer`, `cached_network_image`, `flutter_svg`, `syncfusion_flutter_pdfviewer` |

---

## 🚀 Getting Started

### Prerequisites

- **FVM** (recommended — Flutter **`3.35.0`** pinned in `.fvmrc`) or Flutter SDK `3.35.0+`
- **Dart SDK** `^3.8.1`
- **Android Studio / Xcode** for running on emulators or physical devices
- **Firebase & Maps API Configuration**: Ensure platform-specific configuration files (such as `google-services.json` / `GoogleService-Info.plist`) and environment keys are present.

### Installation & Running

1. **Clone the repository**
   ```bash
   git clone https://github.com/RISHABH-SONII/SMART-SPORTS-USC-SEKAI-ICHI-PRODUCTS.git
   cd SMART-SPORTS-USC-SEKAI-ICHI-PRODUCTS
   ```

2. **Install dependencies**
   ```bash
   fvm flutter pub get
   ```

3. **Run code generation (if modifying Riverpod or JSON models)**
   ```bash
   fvm flutter pub run build_runner build --delete-conflicting-outputs
   ```

4. **Run the application**
   ```bash
   # Default entry point
   fvm flutter run

   # Or target a specific flavor
   fvm flutter run -t lib/main_dev.dart
   fvm flutter run -t lib/main_staging.dart
   fvm flutter run -t lib/main_prod.dart
   ```

5. **Build a release APK**
   ```bash
   fvm flutter build apk --release
   ```

---

## 📦 Download APK (Preview & Review)

- **Android Release APK**: [Download Smart Sports APK](https://drive.google.com/file/d/171lTdVS_j62HFWqVm6RSIM7QDoN2gtgA/view?usp=sharing)

---

<div align="center">
  <sub>Built with Flutter &amp; Riverpod • Version <code>1.0.1+65</code></sub>
</div>
>>>>>>> phase1
