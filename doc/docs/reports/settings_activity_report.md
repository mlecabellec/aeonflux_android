# SettingsActivity Report

## Summary
- **Component**: `SettingsActivity`
- **Role**: Interactive configuration screen for background RSS sync interval, manual sync, WebView cache/cookie purge, and About/Open Source Licenses navigation.

## Technical Analysis
- **Dependency Injection**: Hilt `@AndroidEntryPoint` injecting `DatabaseService`.
- **Layout**: Inflates `R.layout.activity_settings` with toolbar, refresh-interval spinner, manual sync, clear cache, and About controls.
- **Lifecycle & Background Work**: Applies edge-to-edge `WindowInsets`; uses a bounded `ThreadPoolExecutor` for persistence and schedules `WorkManager` periodic (`aeonflux_periodic_rss_sync`) and one-time `RssFetchWorker` tasks.

---
*Reconciled with `368e381` (`TSK-20261223-001`).*