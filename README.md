---

# Protectly - Mobile Safety Application

Protectly is a mobile safety application designed to enhance personal and community safety. The Flutter frontend provides a seamless interface for reporting incidents, receiving real-time alerts, navigating safe routes, sharing live locations, and sending one-tap emergency help signals.

This repository contains the **Flutter frontend** of Protectly, developed as part of a final-year project at **Addis Ababa Science and Technology University**.

---

## Table of Contents

1. [Project Overview](#project-overview)
2. [Features](#features)
3. [Getting Started](#getting-started)
4. [Project Structure](#project-structure)
5. [Dependencies](#dependencies)
6. [Usage](#usage)
7. [Contributing](#contributing)

---

## Project Overview

**Purpose:**
Protectly empowers individuals and communities to stay safe by providing real-time information about hazards, suspicious activities, or emergencies. The application supports anonymous reporting, live location sharing, and one-tap emergency alerts.

**Scope:**

* Submit and view incident reports.
* Receive real-time alerts and notifications.
* Navigate safe routes and identify safe zones (e.g., hospitals, police stations).
* Share live location with trusted contacts.
* Access safety tips and community resources.

**Platform:** Android (Flutter-based frontend)

**Backend:** Django REST API with SQLite (for development)

---

## Features

### 1. User Registration & Authentication

* Email/password sign-up and login
* Profile management (name, emergency contacts, settings)
* Option for anonymous reporting

### 2. Incident Reporting

* Submit incidents with type, description, photos
* Automatic timestamp and GPS location
* View incident reports on an interactive map

### 3. Real-Time Alerts & Maps

* Dynamic map showing incidents, high-risk zones (heatmap), and safe zones
* Push notifications for incidents within user’s radius

### 4. Live Location Sharing

* Share live location with trusted contacts
* Start/stop sharing and time-limited control

### 5. Safe Route Guidance

* Navigate safely by avoiding high-risk zones
* Dynamic route updates based on new incidents

### 6. Emergency Help Signal (SOS)

* One-tap emergency button
* Sends location to trusted contacts

### 7. Community Engagement

* Safety tips and awareness content from verified sources

### 8. Privacy & Security

* User anonymity for reports
* End-to-end encryption for location sharing, media, and alerts

---

## Getting Started

### Prerequisites

* Flutter SDK (≥3.0)
* Android Studio or Visual Studio Code
* Dart SDK
* Android device or emulator
* Backend API (Django REST API) running

### Installation

1. Clone this repository:

   ```bash
   git clone https://github.com/BeimnetTadesse/protectly-frontend.git
   ```
2. Navigate into the project directory:

   ```bash
   cd protectly-frontend
   ```
3. Install Flutter dependencies:

   ```bash
   flutter pub get
   ```
4. Run the app:

   ```bash
   flutter run
   ```

---

## Project Structure

```
Protectly Frontend (Flutter)
├── assets/              # Images, icons, fonts, and other static resources
├── build/               # Generated build files (auto-created by Flutter)
├── ios/                 # iOS-specific project files
├── lib/                 # Main Flutter source code
│   ├── core/            # Core utilities, constants, models, services
│   └── pages/           # App screens/pages
│       ├── home_page.dart
│       ├── login_page.dart
│       ├── main_screen.dart
│       ├── maps_page.dart
│       ├── notification_page.dart
│       ├── profile_page.dart
│       ├── register_page.dart
│       ├── report_page.dart
│       ├── sos_page.dart
│       ├── splash_page.dart
│       └── tips_page.dart
├── linux/               # Linux-specific project files
├── macos/               # macOS-specific project files
├── test/                # Unit and widget tests
├── web/                 # Web-specific project files (optional)
└── main.dart            # App entry point
```

**Notes:**

* `lib/core/` contains shared utilities, constants, models, and API services.
* `lib/pages/` contains all the main screens for user interaction.
* `assets/` includes images, icons, and fonts used in the app.
* `main.dart` is the Flutter entry point that initializes the app and routes.

---

## Dependencies

Key Flutter packages used in the frontend:

* `flutter/material.dart` – Core Flutter UI components
* `http` – API communication
* `flutter_secure_storage` – Secure storage for tokens
* `google_maps_flutter` – Map integration for incidents and routes
* `provider` – State management
* `firebase_messaging` – Push notifications (optional/future)

*(See `pubspec.yaml` for full list of dependencies)*

---

## Usage

* Launch the app → Sign up or log in
* Set up profile and emergency contacts
* Submit incident reports → Photos optional
* View incidents and safe zones on the map
* Share live location with trusted contacts during emergencies
* Use the SOS button for one-tap emergency alerts

---

## Contributing

This is a student project for academic purposes. Contributions are welcome for:

* Bug fixes
* UI improvements
* Feature extensions (e.g., push notifications, real-time updates)

Please submit a pull request or raise an issue for discussion.

---


