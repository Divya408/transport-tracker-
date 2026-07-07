# 🚌 Real-Time Public Transport Tracking System

A production-structured Flutter + Firebase application that lets **drivers**
broadcast their bus's live GPS location, **passengers** track buses on a map
in real time with distance/ETA, and **admins** manage the fleet — built with
Clean Architecture, the Repository Pattern, and zero paid APIs (OpenStreetMap
instead of Google Maps).

---

## 📋 Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Folder Structure](#folder-structure)
- [Tech Stack](#tech-stack)
- [Features](#features)
- [Firestore Data Model](#firestore-data-model)
- [Installation](#installation)
- [Firebase Setup](#firebase-setup)
- [Running the App](#running-the-app)
- [Screenshots](#screenshots)
- [Future Scope](#future-scope)
- [Resume Description](#resume-description)
- [Interview Explanation](#interview-explanation)

---

## ⚠️ Read First: Two One-Command Setup Steps

Everything in this repo — every Dart file, every service, every screen,
Firestore rules, Android Gradle config — is complete, real, working code.
Two platform-specific pieces genuinely cannot be hand-authored correctly
outside their own tooling, so instead of shipping something that *looks*
complete but silently breaks, here's exactly what to run:

1. **iOS Xcode project file** (`ios/Runner.xcodeproj`) — this is a
   generated Xcode project format with internal UUIDs that only Xcode/
   Flutter's own tooling can produce reliably. All the iOS files that
   *can* be hand-written are included (`Info.plist`, `AppDelegate.swift`,
   `Podfile`, storyboards, asset catalog). To generate the project file
   itself, run this once from the project root:
   ```bash
   flutter create --platforms=ios .
   ```
   This only touches the `ios/` folder — your `lib/` code and
   `pubspec.yaml` are untouched.

2. **Android Gradle wrapper binary** (`gradlew`, `gradlew.bat`,
   `gradle-wrapper.jar`) — these are binary/generated launcher scripts.
   Opening the project in Android Studio regenerates them automatically
   on first sync, or run:
   ```bash
   flutter create --platforms=android .
   ```

Both commands are the standard, documented way to add/repair a platform's
scaffolding in an existing Flutter project — this is exactly what you'd do
on any real team, not a workaround specific to this project.

---

## Overview

Public transport in most tier-2/3 cities has no live tracking, leaving
passengers guessing when — or if — their bus is coming. This app solves
that with three role-based experiences sharing one live Firestore backend:

| Role | Can do |
|---|---|
| **Driver** | Start/stop a trip, auto-share GPS every 3s, see speed & live status |
| **Passenger** | Browse buses, see live map, get distance & ETA to their stop |
| **Admin** | Add/remove buses, view all drivers & passengers, monitor fleet status |

---

## Architecture

The app follows **Clean Architecture** with a **Repository Pattern**,
split into four layers so each one can be tested or swapped independently:

```
UI (Screens/Widgets)
        │  reads/writes via
        ▼
Providers (ChangeNotifier — app state)
        │  calls
        ▼
Repositories (business logic)
        │  calls
        ▼
Services (AuthService, FirestoreService, LocationService — raw SDK calls)
        │
        ▼
Firebase (Auth, Firestore, Storage) / Geolocator / OpenStreetMap
```

**Why this matters (and what to say in an interview):** the UI never talks
to Firebase directly. If you swapped Firestore for a REST API tomorrow,
only the `services/` layer would change — every Provider, Repository, and
Screen stays untouched. This is the same separation-of-concerns argument
you'd make for any production mobile app.

```
┌─────────────┐     ┌──────────────┐     ┌────────────────┐     ┌──────────┐
│   Screens   │────▶│  Providers   │────▶│  Repositories   │────▶│ Services │
│ (Flutter UI)│◀────│ (State mgmt) │◀────│ (Business logic)│◀────│(Firebase)│
└─────────────┘     └──────────────┘     └────────────────┘     └──────────┘
```

---

## Folder Structure

```
lib/
├── core/
│   ├── constants/        # AppConstants, FirestoreConstants (no magic strings)
│   ├── models/           # UserModel, BusModel (immutable, Equatable)
│   ├── services/         # AuthService, FirestoreService, LocationService
│   ├── repositories/     # AuthRepository, BusRepository
│   ├── providers/        # AuthProvider, BusProvider, ThemeProvider
│   └── utils/            # Validators, DistanceCalculator
├── screens/
│   ├── splash/
│   ├── auth/             # Login, Register, ForgotPassword
│   ├── home/             # Role-based router (AuthGate)
│   ├── driver/           # DriverDashboardScreen
│   ├── passenger/        # PassengerDashboardScreen, BusDetailsScreen
│   ├── admin/            # AdminDashboardScreen
│   ├── settings/
│   └── profile/
├── widgets/              # CustomTextField, CustomButton, BusListTile, ...
└── main.dart
```

---

## Tech Stack

- **Flutter** (Material 3, Clean Architecture, Repository Pattern)
- **Provider** for state management
- **Firebase Authentication** — email/password
- **Cloud Firestore** — real-time database
- **Firebase Storage** — reserved for profile photos / future assets
- **flutter_map + OpenStreetMap** — no Google Maps API key, no billing
- **geolocator** — live GPS position stream
- **shared_preferences** — persisted dark-mode setting

---

## Features

### Authentication
- Email/password login, registration with role selection (Driver/Passenger)
- Forgot-password flow via Firebase's reset email
- Role-based navigation — `HomeScreen` watches `AuthProvider` and routes to
  the correct dashboard automatically after login

### Driver
- Select an assigned bus and tap **Start Trip**
- Live GPS position is read continuously and **pushed to Firestore every 3
  seconds** (a `Timer.periodic`, decoupled from the raw GPS stream to avoid
  excessive writes/battery drain)
- **Stop Trip** flips the bus to offline instantly for all passengers
- Displays current speed and live/offline status

### Passenger
- Real-time bus list (live buses sorted to the top)
- Tapping a bus opens a live OpenStreetMap view with a marker that moves as
  Firestore snapshots arrive — no manual refresh needed
- **Distance** (Haversine formula) and **ETA** (distance ÷ current speed,
  with a sane fallback average speed if the bus is momentarily stopped)
  calculated from the passenger's own GPS position

### Admin
- Add/delete buses
- View all drivers and passengers (pulled live from Firestore, filtered by
  role)
- See which driver is currently assigned to which bus, and its live status

### Cross-cutting
- Material 3 UI, dark mode (persisted), loading states, error dialogs,
  snackbars, form validation

---

## Firestore Data Model

```
users (collection)
  └── {uid} (document)
        ├── name: string
        ├── email: string
        ├── role: "driver" | "passenger" | "admin"
        └── createdAt: timestamp

buses (collection)
  └── {busId} (document)
        ├── busName: string
        ├── busNumber: string
        ├── route: string
        ├── latitude: number
        ├── longitude: number
        ├── speed: number         (km/h)
        ├── isOnline: boolean
        ├── driverId: string
        ├── driverName: string
        └── lastUpdated: timestamp
```

Security rules (`firestore.rules`, included in this repo) enforce:
- Users can only read their own profile (admins can read all)
- A user can only self-register as `driver` or `passenger` — never `admin`
  (admin accounts must be granted manually in the Firebase Console)
- Only admins can create/delete buses
- A driver can only update the live-tracking fields of the bus assigned to
  them — never rename another bus or forge another driver's data

---

## Installation

**Prerequisites:** Flutter SDK ≥ 3.19, Dart ≥ 3.3, an Android/iOS toolchain
or Chrome for web, and a free [Firebase](https://console.firebase.google.com)
account.

```bash
git clone <your-repo-url>
cd transport_tracker
flutter pub get
```

At this point the app will **not yet run** — you still need your own
Firebase project connected (next section). This is expected: Firebase API
keys are project-specific and can't be shipped in a public template.

---

## Firebase Setup

1. **Create a Firebase project** at
   [console.firebase.google.com](https://console.firebase.google.com).

2. **Enable these products** in the console:
   - Authentication → Sign-in method → **Email/Password**
   - Firestore Database → Create database (start in production mode)
   - Storage (optional, for future profile-photo support)

3. **Connect your Flutter app to Firebase** using the FlutterFire CLI:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Select your project, then select Android / iOS / Web as needed. This
   automatically:
   - Regenerates `lib/firebase_options.dart` with your real keys
   - Creates `android/app/google-services.json`
   - Creates `ios/Runner/GoogleService-Info.plist`

4. **Deploy the included Firestore security rules:**
   ```bash
   npm install -g firebase-tools
   firebase login
   firebase init firestore   # point it at this project, keep the existing firestore.rules
   firebase deploy --only firestore:rules
   ```

5. **Create your first admin account** (admins can't self-register, by
   design — see Security Rules above):
   - Register normally in the app as a Passenger
   - In Firestore Console → `users/{your-uid}` → change `role` to `admin`

6. **Set up `local.properties` for Android:**
   ```bash
   cp android/local.properties.example android/local.properties
   # then edit it with your actual Android SDK and Flutter SDK paths
   ```

---

## Running the App

```bash
flutter pub get
flutter run
```

To build for release:
```bash
flutter build apk --release      # Android
flutter build ios --release      # iOS (requires macOS + Xcode)
flutter build web --release      # Web
```

---

## Screenshots

> Add screenshots here once you've run the app against your own Firebase
> project — e.g.:
>
> `![Login](screenshots/login.png)` `![Passenger Map](screenshots/passenger_map.png)` `![Driver Dashboard](screenshots/driver_dashboard.png)` `![Admin Dashboard](screenshots/admin_dashboard.png)`

---

## Future Scope

- Push notifications (FCM) when a passenger's chosen bus is N minutes away
- Route polylines drawn on the map (not just a marker) using OSRM
- Offline caching of the last known bus position
- Passenger favorite/starred buses with quick access
- Analytics dashboard for admins (average delay, busiest routes)
- Multi-stop route support with per-stop ETA

---

## Resume Description

> **Real-Time Public Transport Tracking System** — Flutter, Firebase,
> OpenStreetMap
> Built a role-based (driver/passenger/admin) live bus-tracking app using
> Clean Architecture and the Repository Pattern. Implemented real-time GPS
> broadcasting via Cloud Firestore snapshots, Haversine-based distance/ETA
> calculation, and Firestore security rules enforcing per-role write
> permissions. Used OpenStreetMap via `flutter_map` to avoid paid mapping
> APIs.

---

## Interview Explanation

If asked to walk through this project in an interview, a strong structure is:

1. **Problem:** Passengers in many cities have no way to know when a bus
   will actually arrive.
2. **Approach:** Firestore's real-time snapshots are a natural fit for
   "live" data without building custom WebSocket infrastructure — every
   passenger watching a bus gets pushed updates automatically.
3. **Architecture decision:** Clean Architecture / Repository Pattern so
   the UI is fully decoupled from Firebase — this is the layer you'd point
   to if asked "how would you test this" or "how would you swap the
   backend."
4. **Interesting engineering detail:** the driver's GPS position is read
   continuously via a `geolocator` stream, but writes to Firestore are
   throttled to once every 3 seconds via a separate `Timer` — this avoids
   excessive Firestore writes (cost + battery) while keeping the UI feeling
   live via the stream's most recent cached value.
5. **Security:** Firestore rules ensure a driver can only update the bus
   assigned to them, and can't rename buses or spoof another driver's data
   — enforced server-side, not just in the app's UI logic.
6. **Trade-off you made:** chose OpenStreetMap over Google Maps to keep the
   project fully free/self-contained for a portfolio piece — worth
   mentioning you understand this trades off some polish (satellite view,
   traffic layer) for zero API-key/billing setup.
