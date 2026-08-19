# Documentation Report Index

This index serves as the primary navigation hub for all technical reports generated during the documentation audit of the AeonFlux project.

## Overview
- **Location**: `doc/docs/reports/`
- **Status**: Active Audit in Progress (Autonomous Mode)
- **Last Updated**: [2026-08-19]

---

## Navigation Tree

### 1. System Architecture & Infrastructure
- [ ] Project Structure Overview ([Link to be updated])
- [ ] Build Systems & Gradle Configuration ([Link to be updated])
- [ ] Development Environment Setup

### 2. Core Database Layer (`core.database`)
- [x] Entity Definitions (see [Entity Report](entities_report.md))
- [x] DAO Implementations (see [DAO Report](dao_report.md))
- [x] Core Infrastructure (see [Core Infra Report](core_infra_report.md))

### 3. Media Services (`core.media`)
- [ ] PlaybackService Logic (Media3 / ExoPlayer) (see [PlaybackService Report](PlaybackService.md))
- [ ] Audio Processing Pipeline (see [AudioSilenceDetector Report](AudioSilenceDetector.md))
- [ ] Cache Management Strategy
- [ ] Audio Playback Activity (see [AudioPlaybackActivity Report](audio_playback_activity_report.md))
- [ ] Video Playback Activity (see [VideoPlaybackActivity Report](video_playback_activity_report.md))

### 4. Application Layer & UI
- [ ] Hilt Dependency Graph Summary
- [ ] MainActivity Entry Points (see [Entry Point Report](entry_point_report.md))
- [ ] View Binding Implementation Audit
- [ ] Import OPML Activity (see [ImportOpmlActivity Report](import_opml_activity_report.md))
- [ ] Export OPML Activity (see [ExportOpmlActivity Report](export_opml_activity_report.md))
- [ ] Settings Activity (see [SettingsActivity Report](settings_activity_report.md))
- [ ] About Activity (see [AboutActivity Report](about_activity_report.md))
- [ ] Private WebView Activity (see [PrivateWebViewActivity Report](private_webview_activity_report.md))
- [ ] WebView Activity (see [WebViewActivity Report](webview_activity_report.md))
- [ ] Item View Activity (see [ItemViewActivity Report](item_view_activity_report.md))
- [ ] Add Source Activity (see [AddSourceActivity Report](add_source_activity_report.md))

### 5. Core Utilities
- [ ] URL Content Detector (see [Core Utility Report](core_utility_report.md))
- [ ] OPML Parser & Exporter (see [Core Utility Report](core_utility_report.md))

### 6. Infrastructure Reports
- [ ] **[Audit Log]** Sequential record of all actions performed by the documentation engine.
- [ ] **[Sequence Diagrams]** PlantUML renderings of critical business flows.

---

## Report Status Tracking
| ID | Section | Target Component | Status | Date |
|---|---|---|---|---|
| R01 | System Architecture | General Overview | Pending |
| R02 | Database Core | Entity/DAO Mapping | Pending |
| ... | ... | ... | ... | ... |

*Note: This index is automatically updated as new reports are generated.*