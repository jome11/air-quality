# Update 4 Implementation Plan: Real Backend Integration (Cloudflare Worker)

Connect the Flutter web app to the real backend Cloudflare Worker API while maintaining mock mode development support.

## User Review Required

> [!IMPORTANT]
> - **Configuration**: `USE_MOCK` defaults to `false`. `API_BASE_URL` comes via `--dart-define`. If `API_BASE_URL` is empty and `USE_MOCK` is `false`, a clear configuration error screen is shown.
> - **Error Shape**: API errors return `{ "detail": string }`. We will parse and display `detail` for 409, 429, 404, 502, 503 errors.
> - **Timezone**: Timestamps from API are ISO 8601 UTC strings parsed and formatted in Africa/Addis_Ababa (UTC+3).
> - **Polling**: 30-second polling interval for latest readings, paused when the browser tab is hidden (Page Visibility API) and resumed/refreshed immediately when visible.
> - **Compare**: Bucket is `hour` for ranges up to 7 days, `day` above. Time-of-day chart built in app by grouping hourly series by local hour (only offered for ranges >= 7 days). CSV export built from series.
> - **Analysis**: 40-second timeout for `POST /api/analysis`. Regenerate button removed (server caches for 1 hour). Shows "Generated at <time>" and sample counts.

## Open Questions

- None. All requirements from Update 4 are fully specified.

## Proposed Changes

### [Core & Configuration]
#### [NEW] [config_error_view.dart](file:///C:/Users/PAVILION/Desktop/air%20quality%20monitor/air_quality_monitor/lib/core/config_error_view.dart)
- Screen shown if `USE_MOCK` is false and `API_BASE_URL` is empty/not provided.

#### [MODIFY] [providers.dart](file:///C:/Users/PAVILION/Desktop/air%20quality%20monitor/air_quality_monitor/lib/core/providers.dart)
- `USE_MOCK` defaults to `false`.
- Check configuration error condition.

### [Models & Repositories]
#### [MODIFY] [air_quality_models.dart](file:///C:/Users/PAVILION/Desktop/air%20quality%20monitor/air_quality_monitor/lib/models/air_quality_models.dart)
- Update models to support null metrics, empty series, ISO parsing, new alert kinds (`a`: Alert, `o`: Back to normal, `f`: Sensor fault), and report metrics.

#### [MODIFY] [air_quality_repository.dart](file:///C:/Users/PAVILION/Desktop/air%20quality%20monitor/air_quality_monitor/lib/repositories/air_quality_repository.dart)
- Fully implement `ApiAirQualityRepository` for locations, readings, compare, alerts, analysis (`POST /api/analysis` with 40s timeout).
- Handle error shapes `{ "detail": string }` across Dio interceptors/exceptions.

### [Features & Behavior Changes]
#### [MODIFY] [overview_viewmodel.dart](file:///C:/Users/PAVILION/Desktop/air%20quality%20monitor/air_quality_monitor/lib/features/overview/presentation/viewmodels/overview_viewmodel.dart)
- 30-second polling interval, Page Visibility API integration (pause when hidden, resume/refresh when visible).
- Use `online` and `last_seen` fields directly from `/api/locations`.

#### [MODIFY] [alerts_view.dart](file:///C:/Users/PAVILION/Desktop/air%20quality%20monitor/air_quality_monitor/lib/features/alerts/presentation/views/alerts_view.dart)
- Map alert kinds: `a` = "Alert" (warning icon), `o` = "Back to normal", `f` = "Sensor fault". Show server text and timestamp.

#### [MODIFY] [compare_view.dart](file:///C:/Users/PAVILION/Desktop/air%20quality%20monitor/air_quality_monitor/lib/features/compare/presentation/views/compare_view.dart)
- Dynamic bucket (`hour` for <= 7 days, `day` for > 7 days).
- Show `sample_count` and `poor_share_pct` in summary table.
- Time-of-day chart for ranges >= 7 days. CSV export from series data.

#### [MODIFY] [analysis_view.dart](file:///C:/Users/PAVILION/Desktop/air%20quality%20monitor/air_quality_monitor/lib/features/analysis/presentation/views/analysis_view.dart)
- Remove Regenerate button.
- Show "Generated at <time>" and data_used sample counts.
- Handle 404 ("No readings in that period"), 429, 502, 503 with friendly messages and Retry.

### [Testing & Documentation]
#### [NEW] [update4_tests.dart](file:///C:/Users/PAVILION/Desktop/air%20quality%20monitor/air_quality_monitor/test/update4_tests.dart)
- Unit tests for new model parsers (null metrics, empty series, ISO parsing, alert kinds).
- Widget tests for "No readings yet" state, error messages (409, 429, 404, 502), and alert kind mapping.
- ApiClient test with fake HTTP adapter for error shape `{ "detail": string }`.
- Update README with release build command (`flutter build web --release --dart-define=API_BASE_URL=https://...`).
