# Navigation by Developer Topics

This index organizes the AeonFlux Android Client documentation by developer topics and operational areas. Use this page as a starting point depending on your discipline.

---

## 📱 Topic A: Reactive MVVM & DB Binding
Focuses on UI components, Room database as Single Source of Truth (SSOT), LiveData reactivity, and Dagger Hilt dependency injection.
- [Architecture Overview](architecture/README.md): Details on Clean Architecture layers, reactive database pattern, and packages setup.
- [App Database Handler](reports/DataLayer/db_implementation_details.md): Room `AppDatabase` (`app/src/main/java/com/aeonflux/app/core/database/AppDatabase.java`) schema and class definitions.
- [Data Access Objects (DAOs)](reports/DataLayer/dao_report_v2.md): Room entity queries (`SourceDao`, `ArticleDao`, `LabelDao`, `KeywordDao`, `PropertyDao`, `SecretDao`, `SettingDao`).

---

## 🎧 Topic B: Background Media Playback
Focuses on persistent background service executions, audio sample handling, and Android Media3 ExoPlayer configurations.
- [ExoPlayer Service](architecture/README.md#architecture-guidelines): Background playback service using `MediaLibraryService`.
- [PlaybackService Implementation](reports/PlaybackService.md): ExoPlayer wrapper (`app/src/main/java/com/aeonflux/app/core/media/PlaybackService.java`).

---

## 🧪 Topic C: Project Rules & Guidelines
Focuses on general code quality, AI agent guidelines, and Java coding standards.
- [Rules Index](architecture/rules_index.md): Entry point for project rules.
- [CS-0010 Quality Standards](architecture/CS-0010.md): Traceability and comment formats.
- [CS-0020 AI Agent Rules](architecture/CS-0020.md): Rules for agent contributions and testing.
- [CS-0030 Java Standards](architecture/CS-0030.md): Parameter defense, null-safety, and OOP patterns.

---

## 🛠️ Topic D: Project Operations & Task Management
Focuses on repository build commands, project roadmap milestones, and task logs.
- [Project Tasks Overview](project/milestones/README.md): Milestones roadmap.
- [Active Documentation Task](project/tasks/TSK-20260804-001.md): First documentation set up task.
- [MainActivity UI & Feeds Tree Task](project/tasks/TSK-20260805-001.md): MainActivity dual drawer, gestures, ItemViewActivity, and Settings task.
- [OPML Import/Export & Background RSS Fetching Task](project/tasks/TSK-20260806-001.md): OPML parsing/exporting, UI drawer commands, and WorkManager RSS fetch task.
- [ItemViewActivity Embedded & Private WebViews Feature](specifications/FR-20260809-001.md): Action buttons, WebViewActivity, PrivateWebViewActivity with JS toggle & privacy hardening.
- [Dynamic Media Content Detection & Playback Engine Feature](specifications/FR-20260809-002.md): UrlContentDetector, AudioPlaybackActivity with Karaoke view, VideoPlaybackActivity, and speed/jump controls.
- [Vosk STT Engine & About Application Activity Feature](specifications/FR-20260809-003.md): VoskTranscriptEngine, AboutActivity with about.html asset, and STT toggle controls.
- [Audio VAD Silence Detector & Background Management Feature](specifications/FR-20260809-004.md): AudioSilenceDetector VAD sentence segmenter, centered auto-scroll, 50-item buffer cap, and background auto-pause/resume lifecycle.

---

## ⚡ Topic E: Development Environment & Android-Kit Provisioner
Focuses on development toolchain provisioning, environment activation scripts, launchers, and virtual device management.
- [Android-Kit Provisioner & Environment Guide](environment/android_kit.md): Automated Cybernetic TUI manager (`helpers/android_kit_setup.py`), activation scripts, turn-key launchers, and Pixel 5/8 AVD setup.

---

## 🚀 Topic F: Google Play Publication & Release Readiness
Focuses on Google Play Console submission workflows, store listing metadata, policy declarations, technical compliance, and pre-release audit findings.
- [Publication Overview & Master Checklist](publication/README.md): Release readiness overview and end-to-end checklist.
- [Administrative & Play Console Guide](publication/administrative_guide.md): Step-by-step Play Console workflow, field values, asset specs, Data Safety, and closed testing rules.
- [Technical Requirements & Quality Constraints](publication/technical_requirements.md): Target API 36, 16 KB page sizes, AAB packaging, R8/signing, FGS/permissions, WebView security, and Android Vitals.
- [Codebase Compliance Audit Report](publication/audit_report.md): Line-by-line review of AeonFlux against Google Play criteria and prioritized remediation roadmap.
- [Privacy Policy](publication/privacy_policy.md): Ready-to-host Privacy Policy aligned with AeonFlux's zero-tracking offline-first design.
- [CS-0040 Google Play Compliance Standards](architecture/CS-0040.md): Permanent project ruleset enforced by `helpers/verify_play_compliance.sh` and CI/CD workflows.
- [TSK-20261223-001 Publication Task Tracker](project/tasks/TSK-20261223-001.md): Done, ongoing, and upcoming tasks (with explicit Google Play Console account-owner actions).
- [REVIEW-00001 Pre-Publication Review](project/reviews/2026/12/REVIEW-00001.md): Formal compliance review record.





