# Feature Map – AeonFlux Android Client

> **Purpose** – High‑level overview of user‑visible capabilities, organised according to the Diátaxis "How‑To" pillar.

## 1. RSS Parsing & Fetching
* **Background sync** – `RssFetchWorker` (WorkManager) periodically pulls all registered RSS sources.
* **Streaming parsing** – `RssFeedParser` converts XML streams into `ArticleEntity` objects.
* **Content‑type detection** – `UrlContentDetector` classifies URLs to decide whether to treat them as audio, video, or generic web pages.
* **User flow** – Users add a feed URL → the app stores a `SourceEntity` → the worker fetches, parses and populates the article list.

## 2. Offline Rendering via WebViews
* When a link is classified as `GENERIC_WEBSITE`, the app opens the URL in an embedded `WebView`.
* Articles are cached locally (HTML stored by WorkManager) so the WebView can render content without network connectivity.
* The rendering pipeline respects Android's `WebView` lifecycle and security settings (JavaScript disabled by default, safe browsing enabled).

## 3. Media Playback Logic (Audio & Video)
* **Audio** – URLs identified as `AUDIO` are handed to `MediaPlayerEngine`/`PlaybackService` using Media3 (`ExoPlayer`).
* **Video** – `VIDEO` URLs are routed to a dedicated video player activity (not shown in the excerpt) that also uses Media3.
* Playback state (position, download status) is persisted in `FeedItemEntity` and restored across process restarts.
* Background playback is supported via `MediaLibraryService` and Android notifications (`MediaNotificationHelper`).

## 4. Open‑Source Management (OPML Import/Export)
* **Import** – `OpmlParser` reads OPML files, creates a hierarchy of `OpmlItem` objects, and translates them into `SourceEntity` entries.
* **Export** – `OpmlExporter` serialises the current feed list back to OPML for sharing.
* **Lifecycle** – See the dedicated PlantUML diagram *OpmlImportLifecycle.puml* for step‑by‑step processing.

---
*This document follows the Diátaxis "How‑To" style: it tells users **what** features exist and **why** they matter, without diving into low‑level API details.*