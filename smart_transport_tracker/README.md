# Smart Public Transport Tracker

A production-grade Flutter app that helps Durban commuters track minibus taxis, buses and rapid transit in real time, plan multi-modal trips, buy QR tickets, and stay informed about service alerts — with offline-first, multilingual and AI-assisted features baked in.

> **Built with**: Flutter 3.22+ · Dart 3.3+ · Supabase · Riverpod · Material 3 · go_router · flutter_map

---

## Features

| | |
|---|---|
| 📍 Real-time tracking | Live vehicle positions on an OpenStreetMap-powered map (Supabase Realtime) |
| 🧭 Multi-modal route planning | Mapbox Directions with haversine fallback; multiple alternatives, fare estimation |
| 🤖 AI delay prediction | Rule-based engine combining traffic, weather, occupancy and time-of-day signals |
| 🎫 QR tickets | Buy, store and validate tickets — works offline, scanner included |
| 🗣️ Voice assistant | Hands-free trip planning (TTS + speech-to-text) |
| 🌦️ Weather card | OpenWeatherMap integration with sunset gradient hero |
| 🚨 Service alerts | Severity-coded with realtime updates |
| ⭐ Favorites & loyalty | Save routes, earn points per trip / rating / share |
| 📊 Operator dashboard | Fleet stats and hourly-ridership chart (fl_chart) |
| 🌙 Dark mode | Full Material 3 light + dark themes |
| 🌍 Multilingual | English + isiZulu (extensible) |
| 🆘 SOS button | Quick emergency action sheet on the home screen |
| 🔌 Offline-first | Hive caches users, tickets, favorites |
| 🎭 Demo mode | Runs end-to-end without any backend keys |

---

## Quick start

```bash
# 1. Generate the platform host projects (Gradle / Xcode) without
#    overwriting the lib/ folder. Only required the first time.
flutter create --org com.example --project-name smart_transport_tracker .

# 2. Install dependencies
flutter pub get

# 3. Run
flutter run
```

The app boots in **demo mode** by default: realistic Durban data, simulated realtime, and a working AI engine — no Supabase or API keys needed.

> ℹ️ The repo intentionally ships only `lib/`, `test/`, the Supabase schema, plus a minimal `AndroidManifest.xml` / `Info.plist`. Running `flutter create .` once fills in the generated host projects (`android/build.gradle`, `ios/Runner.xcodeproj`, …) without touching your Dart code.

---

## Configuration

Copy `.env.example` to `.env` and fill in:

```dotenv
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key

# Optional — used by Mapbox Directions; falls back to haversine if missing
MAPBOX_ACCESS_TOKEN=

# Optional — falls back to a synthesised Durban forecast if missing
OPENWEATHER_API_KEY=

# Defaults for the splash + map (Durban CBD)
DEFAULT_LAT=-29.8587
DEFAULT_LNG=31.0218
```

If `SUPABASE_URL` contains `demo.supabase.co` (the default), the app automatically runs in **demo mode** with no network calls.

### Supabase setup

1. Create a Supabase project.
2. In the SQL editor, run the contents of `supabase/schema.sql`. This creates:
   - `users`, `routes`, `stops`, `vehicles`, `vehicle_locations`, `alerts`, `tickets`, `favorite_routes`, `ratings`
   - Row-level security policies (self-only writes, public reads where appropriate)
   - Realtime publications on `vehicles`, `vehicle_locations` and `alerts`
   - A `handle_new_user()` trigger that mirrors `auth.users` into the `users` table
   - Seed data for 4 Durban routes + 6 stops
3. Paste your project URL and anon key into `.env`.

### iOS extras

If you build for iOS, run `cd ios && pod install` once. The bundled `Info.plist` already contains the camera, microphone, location, and speech-recognition usage descriptions.

---

## Building releases

```bash
# Android (APK)
flutter build apk --release

# Android (Play-Store bundle)
flutter build appbundle --release

# iOS
flutter build ios --release
```

---

## Project structure

```
lib/
├── config/                  # EnvConfig (.env loading + demo-mode flag)
├── core/
│   ├── constants/           # App-wide static values (fares, peak hours, …)
│   ├── errors/              # Sealed Failure hierarchy
│   └── utils/               # Result, validators, formatters, geo, logger
├── localization/            # In-code EN + isiZulu strings
├── models/                  # Immutable data classes + sealed enums
├── providers/               # Riverpod state notifiers + async providers
├── repositories/            # Auth, transport, tickets, favorites, ratings
├── routes/                  # go_router definition with auth-aware redirects
├── screens/
│   ├── admin/               # Operator dashboard (fl_chart bar chart)
│   ├── alerts/              # Service alerts list
│   ├── auth/                # Login, register, forgot-password
│   ├── home/                # MainShell + Home dashboard
│   ├── onboarding/          # Animated splash + 3-page intro
│   ├── profile/             # Profile + settings
│   ├── routes/              # Route planner with map preview
│   ├── tickets/             # List, detail (QR), scanner
│   └── tracking/            # Live map + voice assistant
├── services/                # Supabase, location, weather, routing, AI, voice, notifications, demo
├── theme/                   # Colors + Material 3 light/dark themes
├── widgets/                 # Shared cards + common widgets (skeleton, badges, …)
└── main.dart                # Bootstrap (initialise services, run app)
supabase/schema.sql          # Full SQL schema with RLS + realtime + seed
```

---

## Tech notes

- **State**: `flutter_riverpod` `StateNotifier` (no codegen, so `build_runner` is optional).
- **Maps**: `flutter_map` over OSM tiles (no Google Maps key required).
- **Realtime**: Supabase Postgres-changes channels; falls back to a 4-second tick in demo mode.
- **AI engine**: rule-based scorer (peak hour, speed, occupancy, weather, route hash) clamped to 0–100, then mapped to four delay levels with confidence + factors. Easy to swap for an ML model later.
- **Fare formula**: `(baseFare + distanceKm × ratePerKm) × transportMultiplier × peakMultiplier`.
- **Tests**: `test/utils_test.dart` covers validators, formatters, geo and fares; `test/widget_test.dart` smoke-tests the splash.

---

## License

MIT — do whatever you like, but a credit is appreciated.
