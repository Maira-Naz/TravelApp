# Roam Travel App

A mobile travel planner for exploring Pakistan, built with **Flutter** and **Dart** for Android and iOS.

Roam helps users plan trips, manage budgets, track bookings, mark places as visited and keep a travel history. It is a **tracker app**: users record their trips, bookings and places, and nothing is bought or paid in the app.

---

## Features

| Area | What the user gets |
|---|---|
| **Accounts** | Sign up (name, email, password, optional photo), login, forgot password, email verification, edit profile, delete account, log out. Password strength rules and a show/hide eye. |
| **Trips** | Add your own trips (family, university, etc.) with dates, travellers and budget. Each trip has **Itinerary**, **Budget**, **Places** and **Details** tabs. |
| **Bookings** | Add a booking from the Bookings tab or tap **Mark as booked** on a destination. One form handles hotel, flight, bus, train, car rental, food, tour or other. Each booking has a details screen and is kept inside a trip. |
| **Visited** | A Visited / Not visited screen for the current trip, with counters and progress. |
| **Destinations** | Destination list and search, with real data loaded from Cloud Firestore. Each destination has **About, Hotels, Food, Spots and Reviews** tabs, a **Mark as booked** button, and spots can be added to your current trip. |
| **Place requests** | If a place is missing, the user can request it and gets notified when it is added or answered. |
| **Weather** | Live weather from Open-Meteo: now, 3 days, hour by hour, details, advice on where to go and a packing list. Last result is cached for offline use. |
| **Trip alerts** | Every ongoing or upcoming trip is checked for heavy snow, heavy rain (flood or landslide risk), strong wind, recent earthquakes, and GDACS flood, cyclone and wildfire alerts. Shown as a banner on Home, a card inside the trip, and a phone notification. |
| **Notifications** | Every inbox message (alerts, bookings, trips, place replies) also appears as a phone notification. |
| **Map** | OpenStreetMap map with place search, long-press pins, trip pins, a trip picker and favourites. |
| **Profile** | Saved places, notifications, language, help, and clickable stat boxes. |
| **Look and feel** | Forest-green theme, Fraunces and DM Sans fonts, hover and press effects, confirmation and undo for deletes (Undo closes after 5 seconds). |

---

## Tech stack

- **Flutter / Dart** (Android and iOS)
- **Firebase Authentication**: email and password login
- **Cloud Firestore**: user data and destination data
- **Open-Meteo**: weather and forecast (no API key)
- **USGS** and **GDACS**: earthquake and disaster alerts (no API key)
- **OpenStreetMap + flutter_map**, **Nominatim** for place search (no API key)

### Packages

| Package | Used for |
|---|---|
| `firebase_core`, `firebase_auth`, `cloud_firestore` | Firebase connection, login, data storage |
| `google_fonts` | Fraunces and DM Sans fonts |
| `image_picker`, `path_provider` | Profile photo |
| `shared_preferences` | Small device-only values, offline weather copy |
| `http` | Weather, alerts and place search requests |
| `flutter_map`, `latlong2` | Map and coordinates |
| `flutter_local_notifications` | Phone notifications |
| `workmanager` | Background alert check about every 6 hours (Android) |
| `geolocator` | Distance between a trip and a GDACS event |

---

## Project structure

```
lib/
├── core/            core.dart (colours, shared widgets), models.dart,
│                    app_state, storage, media
├── features/
│   ├── auth/
│   ├── home/
│   ├── trips/          trip_store
│   ├── bookings/
│   ├── destinations/   place_service
│   ├── map/            map_service
│   ├── weather/        weather_service
│   ├── visited/
│   ├── saved_places/
│   ├── notifications/
│   ├── alerts/         alert_service
│   ├── profile/
│   └── language/
└── main.dart
```

Each feature folder holds its screens and its service.

---

## How it works

**State.** Screens read `TripStore` (trips, stops, expenses, places, bookings), `AppState` (saved places, language, notification settings) and `UserStore` (name, email, photo). When something changes, the screen redraws at once.

**Database layer.** The `Store` class keeps an in-memory copy and saves in the background to Firestore at `users/{uid}/data/{key}`. Nested lists are stored as JSON text. On startup the app reads what is saved on the phone first, and asks the server only if nothing is there.

**Destinations.** Destination data (places, hotels, food, spots, reviews, best time, altitude) is stored in the Firestore `destinations` collection and read by the app, so new places can be added from the Firebase console without an app update.

**Bookings and trips.** One form serves Mark as booked, Add booking and Edit. Saving a booking creates or joins a trip (`"<Place> trip"` or the typed name). A later booking with the same trip name joins that trip and the dates widen to cover it.

**Place requests.** A search with no result saves a request on the account and in a `placeRequests` collection. A listener notifies the user when the place is added, or when the request gets a reply or the status `ready`.

**Trip alerts.** `alert_service` finds each trip's position and applies fixed rules:

- Open-Meteo: snow over 20 cm or rain over 50 mm in a day is **HIGH**; wind gusts over 70 km/h is **MEDIUM**
- USGS: earthquake above magnitude 5.0 within 100 km in the last 24 hours is **HIGH**
- GDACS: orange or red flood, cyclone or wildfire event within 300 km in the last 3 days

Ongoing trips use today's forecast; upcoming trips use their dates (up to 16 days ahead). Each alert is sent once, and alerts can be turned off in notification settings. The check runs when the app opens, when trips change, and about every 6 hours through `workmanager`.

> **Note:** Alerts are rule-based warnings, not official forecasts or predictions. Earthquake alerts report events that already happened, and landslides and road closures are not covered. PMD and NDMA advisories are not included.

---

## Firestore data layout

```
users/{uid}                        profile: name, email, createdAt
users/{uid}/data/trips             all of the user's trips
users/{uid}/data/trip_stops        itinerary stops
users/{uid}/data/trip_expenses     expenses
users/{uid}/data/trip_places       places to visit
users/{uid}/data/bookings          tracked bookings
users/{uid}/data/saved_places      saved destinations
users/{uid}/data/saved_map_places  map favourites
users/{uid}/data/place_requests    places this user asked for
users/{uid}/data/inbox             in-app notifications
users/{uid}/data/language, notif_settings
placeRequests                      places all users asked for (reply and status)
destinations                       destination data read by the app
```

To answer a place request, open its document in `placeRequests` and add a reply text, or set status to `ready`. The user is notified.

---

## Offline behaviour

| Works offline | Needs internet |
|---|---|
| Trips: add, edit, delete, view | Create account, login, password reset |
| Expenses, stops, places | Resend verification email |
| Bookings (Mark as booked, Add booking) | Delete account |
| Profile, language, notification settings | Map tiles and place search |
| Saved places and favourites | Fresh weather |
| Last weather result per place | Alert checks (Open-Meteo, USGS, GDACS) |
| Earlier alerts and inbox messages | Loading new places, sending place requests (saved and sent later) |
| Opening the app (stays logged in) | |

Changes show instantly and are queued on the phone. They sync when the phone is online and the app is open. If the same account is used on two phones, the last change wins.

---

## Getting started

### Prerequisites

- Flutter SDK
- A Firebase project
- Android Studio or Xcode

### 1. Clone and install

```bash
git clone <your-repo-url>
cd roam
flutter pub get
```

### 2. Set up Firebase

1. Create a Firebase project.
2. In **Authentication → Sign-in method**, enable **Email/Password**.
3. In **Firestore**, create the database (Standard edition, location `asia-south1`, production mode).
4. Publish Firestore rules so that each user reads and writes only their own data, destinations are public to read, and `placeRequests` can be created and read by their owner.
5. Upload your destination data to the `destinations` collection.
6. Connect the app:

   ```bash
   flutterfire configure
   ```

   Choose **android** and **ios** only, and answer `n` to reusing `firebase.json`.
7. In Google Cloud, restrict each key by package name and SHA-1 (Android) or bundle ID (iOS), and add the SHA-1 in Firebase project settings.

### 3. Platform settings

- In `android/app/src/main/AndroidManifest.xml`, add the `INTERNET` and `POST_NOTIFICATIONS` permissions.
- In `android/app/build.gradle`, turn on core library desugaring (needed by `flutter_local_notifications`).
- In `map_screen.dart`, set `userAgentPackageName` to your own application ID.

### 4. Run

```bash
flutter run
```

After adding packages, stop the app completely and run it again. A hot reload is not enough.

### 5. Test

Sign up, check **Authentication → Users**, add a trip, then check **Firestore → Data**. Open a destination and confirm its tabs load from Firestore.

Weather, alerts and maps need no API key.

---

## Files that must never be committed

| File | Why |
|---|---|
| `lib/firebase_options.dart` | Contains Firebase keys |
| `firebase.json`, `.firebaserc` | Firebase project IDs |
| `android/app/google-services.json` | Android platform keys |
| `ios/Runner/GoogleService-Info.plist` | iOS platform keys |
| `lib/api_keys.dart` | Any API keys (use `lib/api_keys.example.dart` as the safe copy) |
| `*.jks`, `*.keystore`, `key.properties` | App signing keys. Keep a private backup; losing them means you cannot update the app |

Before every commit, run `git status` to make sure none of these files are listed. Enable GitHub secret scanning and push protection, and consider keeping the repository private.

---

## Roadmap

- **Language:** only English is offered now. Translations (Urdu, Chinese, French) are planned.
- **Instant push notifications:** phone notifications currently arrive at the next background check (about every 6 hours) when the app is closed. Instant push needs Firebase Cloud Messaging and a sender such as a Cloud Function.

---

## Data sources and credits

- Weather: [Open-Meteo](https://open-meteo.com)
- Earthquakes: [USGS](https://earthquake.usgs.gov)
- Disaster alerts: [GDACS](https://www.gdacs.org)
- Maps: © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors, via `flutter_map`
- Place search: Nominatim

Hotel and food prices shown in the app are approximate and for reference only.
