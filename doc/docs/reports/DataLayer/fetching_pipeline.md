# Fetching Pipeline Report

## Overview
This report documents the end‑to‑end data‑fetching pipeline used by the **AeonFlux Android** client for RSS/Atom feeds. The pipeline consists of four logical stages:

```
Raw URL → Fetcher (RssFetchWorker) → Parser (RssFeedParser) → Local DB persistence (DatabaseService)
```

Each stage runs in a **background execution context** (WorkManager) and incorporates reliability mechanisms such as time‑outs, per‑source error handling, status tracking, and retry policies.

---

## 1. RssFeedParser – Parsing Complexities

* **Universal RSS/Atom support** – The parser treats `<item>` (RSS) and `<entry>` (Atom) as interchangeable containers (`inItem` flag). This allows a single implementation to handle both formats.
* **Graceful attribute handling** – For `<link>` tags the parser first checks the `href` attribute; if absent it falls back to the element text content. This covers both Atom (`<link href="..."/>`) and RSS (`<link>http://…</link>`).
* **Optional element handling** – Tags such as `<guid>`, `<author>`, `<dc:creator>`, `<description>`, `<summary>` and `<content>` are read only when present. Missing fields do not abort parsing; defaults are supplied later (e.g., title defaults to the URL or a generated UUID).
* **Safe text extraction** – The private `safeNextText` helper shields the parser from malformed XML or unexpected token errors. Any exception inside the tag‑reading block is logged at `FINE` level and the parser continues.
* **GUID/URL resolution** – When the `<guid>` or `<id>` is a proper HTTP(S) URL it becomes the resolved URL; otherwise the parser falls back to the `<link>` value. If both are missing a generated UUID‑based identifier (`art_<8‑char‑uuid>`) is used.
* **Thread‑safety & immutability** – The resulting list of `ArticleEntity` objects is wrapped with `Collections.unmodifiableList`, preventing accidental modification downstream.
* **Logging & error resilience** – Parsing errors are captured with `Level.FINE` for individual tags and `Level.SEVERE` for fatal XML failures, while still returning any successfully parsed articles.

---

## 2. RssFetchWorker – WorkManager Integration & Retry Strategies

| Aspect | Detail |
|---|---|
| **Worker type** | Extends `androidx.work.Worker`. Executed by WorkManager on a background thread. |
| **Entry point** | `doWork()` logs start, fetches all `SourceEntity` records from `DatabaseService`. |
| **Per‑source processing** | For each source, `fetchAndSeedSource(source)` is invoked. Errors for a single source are caught, the source status (`lastFetchStatus`) is updated, and processing continues with the next source. |
| **Network time‑outs** | `HttpURLConnection` configured with 8 s connect and read time‑outs. |
| **Result handling** | * `Result.success()` – normal completion after all sources processed. * `Result.retry()` – returned only on a fatal exception that aborts the whole worker (e.g., unexpected runtime exception). |
| **Status tracking** | After a successful fetch the source’s `lastRefreshedAt` and `lastFetchStatus = "SUCCESS"` are persisted. On error the status records the exception message. |
| **Retry policy** | WorkManager’s built‑in back‑off (exponential, default) is applied automatically when `Result.retry()` is returned. Individual source failures do **not** trigger a global retry; they are recorded and the worker proceeds, preventing a single flaky feed from blocking the whole schedule. |
| **Logging** | Uses `java.util.logging.Logger` with `INFO`, `WARNING`, and `SEVERE` levels for visibility in Logcat. |

---

## 3. Result Handover to DatabaseService

1. **Parsing result** – `RssFeedParser.parseFeedItems` returns a list of `ArticleEntity` instances.
2. **Persistence loop** – Inside `fetchAndSeedSource`, each article is fed to `databaseService.insertArticle(article)`. The service:
   * Inserts the article via `AppDatabase.articleDao()`.
   * Emits a *create* event to any registered `OnEntityChangeListener` (observer pattern).
3. **Source metadata update** – After a successful fetch, the worker updates the corresponding `SourceEntity` (`lastRefreshedAt`, `lastFetchStatus`) via `databaseService.updateSource(source)`. This keeps UI layers (LiveData observers) in sync.
4. **Thread‑safety** – All DB operations are executed on the WorkManager thread; `DatabaseService` internally uses Room which handles its own thread‑confined transactions.

---

## 4. Reliability Features

* **Per‑source isolation** – Failures in one feed do not impact others; each source is processed in a `try/catch` block.
* **Explicit status fields** – `SourceEntity.lastFetchStatus` records success or detailed error, enabling UI feedback and manual retry.
* **WorkManager back‑off** – Global fatal errors trigger `Result.retry()`; WorkManager applies exponential back‑off, guaranteeing eventual re‑execution.
* **Connection time‑outs** – 8 s connect/read limits protect against hung network calls.
* **Logging granularity** – Fine‑grained logs (including `FINE` for tag parsing) aid post‑mortem analysis.
* **Immutability of parsed data** – `Collections.unmodifiableList` prevents downstream modification bugs.
* **Observer notifications** – `DatabaseService` notifies registered listeners after each insert, allowing UI layers to react without polling.

---

## 5. Diagram
Below is the PlantUML component diagram that visualises the data flow.

```plantuml
@startuml
!include <plantuml/stdlib>

package "Network" {
  [Raw URL] as URL
  URL --> RssFetchWorker : HTTP GET
}

package "Worker" {
  class RssFetchWorker {
    +doWork()
    +fetchAndSeedSource(SourceEntity)
  }
}

package "Parser" {
  class RssFeedParser {
    +parseFeedItems(InputStream, String): List<ArticleEntity>
  }
}

package "Database" {
  class DatabaseService {
    +insertArticle(ArticleEntity)
    +updateSource(SourceEntity)
  }
  DatabaseService --> ArticleEntity : persist
  DatabaseService --> SourceEntity : update status
}

URL --> RssFetchWorker : fetch URL
RssFetchWorker --> RssFeedParser : stream
RssFeedParser --> DatabaseService : article list
RssFetchWorker --> DatabaseService : source status update
@enduml
```

---

*Generated on* `$(date)`.
