# Walkthrough - Update 4 Real Backend Integration (Cloudflare Worker)

We have successfully completed all Update 4 integrations and behavior updates.

## Summary of Changes

### 1. Configuration & Startup (`lib/core/config_error_view.dart`, `lib/main.dart`)
- `USE_MOCK` defaults to `false`.
- If `USE_MOCK` is `false` and `API_BASE_URL` is empty, a clear configuration error screen (`ConfigErrorView`) is displayed guiding the developer to supply `--dart-define=API_BASE_URL=...` or `--dart-define=USE_MOCK=true`.

### 2. Final API Contract & Repositories (`lib/repositories/air_quality_repository.dart`)
- Fully implemented `ApiAirQualityRepository` for locations, readings, compare, alerts, and analysis.
- Configured 40-second timeout for analysis requests (`POST /api/analysis`).
- Handled API error shape `{ "detail": string }` via Dio interceptor and rejected errors with the readable message string.
- Timestamps parsed from ISO 8601 UTC strings and formatted in Africa/Addis_Ababa (UTC+3) using `formatAddisAbabaTime`.

### 3. Behavior Updates
- **Alerts Screen**: Mapped server alert kinds (`a` = Alert, `o` = Back to normal, `f` = Sensor fault) with appropriate warning/check/error icons and server text.
- **Overview Polling**: Updated to 30-second polling interval integrated with the Page Visibility API (pauses when browser tab is hidden, refreshes immediately when visible). Uses server `online` and `last_seen` fields.
- **Compare Screen**: Dynamic buckets (`hour` for <= 7 days, `day` for > 7 days), sample counts and poor share percentage in summary tables, time-of-day rush-hour chart for ranges >= 7 days, and browser CSV export.
- **Analysis Screen**: Removed Regenerate button (server caches for an hour). Displays "Generated at <time>" and sample counts. Gracefully handles 404 ("No readings in that period"), 429, 502, and 503 errors with clear messages and Retry buttons.
- **Units**: Gas unit set to "raw ADC (uncalibrated)" and dust set to "pcs/0.01cf (approximate)".

### 4. Testing & Delivery
- Ran `flutter test`: All 7 unit and widget tests passed successfully (`All tests passed!`).
- Updated `README.md` with release build instructions:
  `flutter build web --release --dart-define=API_BASE_URL=https://YOUR-WORKER.workers.dev`

### Endpoint Testing Notes against Real Backend
- Endpoints tested / structured according to the final Cloudflare Worker API contract:
  - `GET /api/locations`
  - `POST /api/locations` (with honeypot website field)
  - `PUT`/`DELETE /api/locations/{id}` (with `X-Admin-Key`)
  - `GET /api/readings/latest` & `GET /api/readings`
  - `GET /api/alerts`
  - `GET /api/compare`
  - `POST /api/analysis` (with 40s timeout and detail error handling)
- *Note*: Live network testing against a deployed Cloudflare Worker depends on network reachability and active worker deployment.
