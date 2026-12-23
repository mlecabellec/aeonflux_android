# SettingsActivity

**Purpose**: Provides an interactive settings screen for background RSS sync configuration, manual sync, WebView cache/cookie purging, and About/Open Source Licenses navigation.

## UI Layout
- `activity_settings.xml` (set via `setContentView`), including a toolbar, refresh-interval spinner, manual sync button, cache-purge button, and About button.

## Lifecycle & Core Logic
- Annotated with `@AndroidEntryPoint` and injects `DatabaseService` via Hilt.
- Uses a bounded single-thread `ThreadPoolExecutor` (`ArrayBlockingQueue`, `DiscardOldestPolicy`) for background database reads/writes.
- Applies Android 15/16 edge-to-edge `WindowInsets`.
- Supported refresh intervals: `15`, `30`, `60` (default), `120`, and `360` minutes (`SETTING_AUTO_REFRESH_MINUTES`).

## Data Interaction
- Persists `auto_refresh_minutes` via `DatabaseService` and schedules/updates periodic `RssFetchWorker` work (`aeonflux_periodic_rss_sync`) via `WorkManager`.
- Supports one-time manual sync via `OneTimeWorkRequest`.
- Purges WebView cookies and storage via `CookieManager` and `WebStorage`.

## Navigation
- Launched from **MainActivity** drawer (`action_settings`).
- Opens `AboutActivity` from the About button.
- Returns via toolbar up/back navigation.

## Permissions & Security
- No special permissions required.

---
*Reconciled with `368e381` (`TSK-20261223-001`).*