# Ethiopia Air Quality Monitor (Merkato vs AASTU) - Flutter Web Frontend

A responsive Flutter web frontend for an IoT air quality monitoring project featuring MVVM feature-first architecture, OpenStreetMap integration (`flutter_map` & `latlong2`), Locations Manager with Nominatim geocoding proxy, AI Analysis screen, and a clean visual design reset (flat surfaces, 1px borders, zero gradients).

## Architecture & Folder Structure (MVVM Feature-First)
```
lib/
  main.dart
  app/            (router, theme, app shell)
  core/           (api client, constants, csv downloader)
  features/
    overview/     data/ domain/ presentation/{views,viewmodels,widgets}
    compare/      same layout
    history/      same layout
    alerts/       same layout
    locations/    same layout (OpenStreetMap, add/edit/delete, Admin Key)
    analysis/     same layout (AI analysis, memory cache, disclaimers)
    about/        views only
```

- **ViewModels**: Riverpod `StateNotifier` classes. Views are pure widgets watching immutable state and calling ViewModel methods.
- **Repositories**: Abstract interfaces with `ApiAirQualityRepository` and `MockAirQualityRepository` chosen via `USE_MOCK`.
- **Models**: Immutable data classes with `copyWith`, `fromJson`, and `toJson`.

---

## Getting Started & Running Locally

### 1. Run in Mock Data Mode (No backend required)
```bash
flutter run -d chrome --dart-define=USE_MOCK=true
```

### 2. Run against Backend API
```bash
flutter run -d chrome --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://localhost:8000
```

---

## Key Features & Guidelines

1. **Locations Manager & OpenStreetMap**:
   - Uses `flutter_map` and `latlong2` with OSM tile URL constant (`https://tile.openstreetmap.org/{z}/{x}/{y}.png`) and attribution `"© OpenStreetMap contributors"`.
   - Nominatim geocoding search (`GET /api/geocode?q=...`) triggers only on submission/Enter (respecting usage policy).
   - Write actions (Add, Edit, Delete) require entering an **Admin Key** via the in-memory dialog. The key is stored in memory only and sent via the `X-Admin-Key` header.

2. **AI Analysis Screen**:
   - Sends requests to `POST /api/analysis` (proxied to backend LLM).
   - Cached in memory per location/time-range pair. Includes required AI disclaimers and contextual phrasing ("may be related to").

3. **Visual Design Reset**:
   - Flat solid surfaces, 1px borders, 8px corner radius, zero gradients.
   - Neutral surface for all metric cards. Status displayed as small colored dot + plain text + 3px left border on location card.

---

## Running Tests
```bash
flutter test
```

---

## Deployment (Cloudflare Pages)
- Build command: `flutter build web --release --dart-define=API_BASE_URL=https://YOUR_API_URL`
- Output directory: `build/web`
- SPA routing handled via `web/_redirects` (`/* /index.html 200`).
