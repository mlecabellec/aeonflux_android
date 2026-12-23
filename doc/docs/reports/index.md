# Documentation Report Index

This index serves as the primary navigation hub for all technical reports generated during the documentation audit of the AeonFlux project.

## Overview
- **Location**: `doc/docs/reports/`
- **Status**: Active Audit in Progress (Autonomous Mode)
- **Last Updated**: [2026-08-19]

---

## Navigation Tree

### 1. System Architecture & Infrastructure
- [x] Build System & Configuration Analysis ([01_build_system_analysis.md](01_build_system_analysis.md))
- [x] Gradle System Report ([SystemConfig/gradle_system_report.md](SystemConfig/gradle_system_report.md))
- [x] Build System Architecture ([Architecture/build-system.md](Architecture/build-system.md))
- [x] Cross-Layer Integration ([Architecture/cross_layer_integration.md](Architecture/cross_layer_integration.md))
- [x] Infrastructure Report ([Architecture/infrastructure_report.md](Architecture/infrastructure_report.md))
- [x] Performance Report ([SystemConfig/performance_report.md](SystemConfig/performance_report.md))

### 2. Core Database Layer (`core.database`)
- [x] Entity Definitions (see [Entity Report](entities_report.md))
- [x] DAO Implementations (see [DAO Report](dao_report.md))
- [x] Core Infrastructure (see [Core Infra Report](core_infra_report.md))

### 3. Media Services (`core.media`)
- [x] PlaybackService Logic (Media3 / ExoPlayer) (see [PlaybackService Report](PlaybackService.md)) *(manifest registration removed in `368e381`)*
- [x] Audio Processing Pipeline (see [AudioSilenceDetector Report](AudioSilenceDetector.md))
- [x] Media Notification Helper (see [MediaEngine/MediaNotificationHelper.md](MediaEngine/MediaNotificationHelper.md))
- [x] Player Engine (see [MediaEngine/PlayerEngine.md](MediaEngine/PlayerEngine.md))
- [x] Audio Playback Activity (see [AudioPlaybackActivity Detail](UI_Flows/activity_detail_AudioPlaybackActivity.md))
- [x] Video Playback Activity (see [VideoPlaybackActivity Detail](UI_Flows/activity_detail_VideoPlaybackActivity.md))

### 4. Application Layer & UI
- [x] MainActivity Entry Points (see [Entry Point Report](entry_point_report.md))
- [x] Import OPML Activity (see [ImportOpmlActivity Report](import_opml_activity_report.md))
- [x] Export OPML Activity (see [ExportOpmlActivity Report](export_opml_activity_report.md))
- [x] Settings Activity (see [SettingsActivity Report](settings_activity_report.md))
- [x] About Activity (see [AboutActivity Report](about_activity_report.md))
- [x] Private WebView Activity (see [PrivateWebViewActivity Report](private_webview_activity_report.md))
- [x] Item View Activity (see [ItemViewActivity Report](item_view_activity_report.md))
- [x] Add Source Activity (see [AddSourceActivity Detail](UI_Flows/activity_detail_AddSourceActivity.md))

### 5. Core Utilities & Features
- [x] URL Content Detector (see [features/UrlContentDetector.md](features/UrlContentDetector.md))
- [x] RSS Feed Parser (see [features/RssFeedParser.md](features/RssFeedParser.md))
- [x] RSS Fetch Worker (see [features/RssFetchWorker.md](features/RssFetchWorker.md))
- [x] Feature Map (see [features/feature_map.md](features/feature_map.md))

### 6. Infrastructure Reports
- [x] **[Navigation Graph]** ([UI_Flows/navigation_graph.md](UI_Flows/navigation_graph.md))
- [x] **[Sequence Diagrams]** PlantUML sources under `UI_Flows/`, `Architecture/`, `DataLayer/`, `MediaEngine/`, and `features/`.

---

## Report Status Tracking
| ID | Section | Target Component | Status | Date |
|---|---|---|---|---|
| R01 | System Architecture | General Overview | Pending |
| R02 | Database Core | Entity/DAO Mapping | Pending |
| ... | ... | ... | ... | ... |

*Note: This index is automatically updated as new reports are generated.*