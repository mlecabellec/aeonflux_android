# RssFetchWorker

> **Reference** – Background `WorkManager` worker that fetches RSS feeds and persists new articles.

## Purpose
`RssFetchWorker` is scheduled by WorkManager (periodic or one‑off) to keep the local article database up‑to‑date. It iterates over all `SourceEntity` records, performs an HTTP GET, parses the feed and stores the resulting `ArticleEntity` objects.

## Core Flow
```mermaid
flowchart TD
    A[Start Worker] --> B{DatabaseService available?}
    B -- No --> C[Fail]
    B -- Yes --> D[Load all SourceEntity]
    D --> E{Sources empty?}
    E -- Yes --> F[Success (nothing to fetch)]
    E -- No --> G[Loop over each SourceEntity]
    G --> H{Valid URL?}
    H -- No --> I[Log warning & continue]
    H -- Yes --> J[fetchAndSeedSource(source)]
    J --> K{Fetch succeeded?}
    K -- Yes --> L[Update source timestamps & status]
    K -- No --> M[Record error status]
    L --> N[Persist article list]
    M --> N
    N --> G
    G --> O[All sources processed]
    O --> P[Log summary & Success]
    C --> Q[Retry or Fail]
```

## Key Methods
* `doWork()` – Entry point required by `Worker`. Handles orchestration, logging and error handling.
* `fetchAndSeedSource(SourceEntity source)` – Performs the HTTP GET, creates an `RssFeedParser`, parses the stream into `ArticleEntity` list and persists each article via `DatabaseService`.

## Important Behaviours
* **Timeouts** – Connection and read timeouts are set to 8 seconds to keep the worker responsive.
* **Logging** – Uses `java.util.logging.Logger` with `INFO`/`WARNING`/`SEVERE` to surface network errors and parsing problems.
* **Error handling** – On per‑source failure the worker records `lastFetchStatus` on the `SourceEntity` and continues processing remaining sources.
* **Result** – Returns `Result.success()` if the overall execution completes without uncaught exceptions; otherwise returns `Result.retry()` on fatal errors.

## Interaction with Other Components
* **DatabaseService** – Provides `getAllSources()`, `updateSource(source)`, `insertArticle(article)`. It abstracts the Room DAO layer.
* **RssFeedParser** – Stateless parser that turns an InputStream into domain `ArticleEntity` objects.
* **WorkManager** – Scheduling is defined elsewhere (likely in an `AppInitializer` or a Hilt module) using `PeriodicWorkRequestBuilder`.

---
*This documentation is a **Reference** page following Diátaxis principles, describing the implementation contract and operational details.*