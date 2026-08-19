# Database Implementation Details

## Overview
The **AeonFlux Android** client uses **Room** (an abstraction over SQLite) as its persistence layer.  `DatabaseService` acts as a façade that centralises CRUD operations, observer management and transaction handling.

---

## 1. Long‑Running Operation Handling

| Operation | Where it occurs | Threading Strategy |
|-----------|----------------|--------------------|
| **Read‑status update** (`updateReadStatusAsync`) | `DatabaseService.updateReadStatusAsync` | Executes a `java.util.concurrent.Executors.newSingleThreadExecutor()` task that writes the `is_read` flag off the UI thread. Errors are swallowed to avoid UI disruption. |
| **OPML feed import** | `ImportOpmlActivity` (UI Activity) | A dedicated `Executors.newSingleThreadExecutor()` processes the whole import: parsing, flattening, DB insertion and the *initial* network fetch of the feed. Each individual feed’s HTTP fetch runs in its own single‑thread executor created inside `processFeedItem`. |
| **Background article fetch** | Inside `processFeedItem` after source insertion | Same executor pattern – a new single‑thread executor per source performs the HTTP request and parses RSS items, inserting each article via `DatabaseService.insertArticle`. |
| **Transaction batch inserts** | `DatabaseService.runInTransaction` | Delegates to `RoomDatabase.runInTransaction(Runnable)`. Callers (e.g., bulk DAO `@Insert` methods) are expected to wrap multiple writes in this method to guarantee atomicity. |

### Key Points
* UI code never blocks on DB writes – all potentially long‑running DB actions are dispatched to a background executor.
* `DatabaseService` itself does **not** enforce a thread‑policy; callers must respect Room’s rule that database access must not be performed on the main thread. The surrounding Activities already adhere to this by using executors.
* Errors in asynchronous tasks are logged; the import continues processing remaining feeds, providing resilience against a single malformed feed.

---

## 2. Concurrency Model for DAO Interactions

1. **Thread‑Safe Listener Registry**
   * `listeners` – a `ConcurrentHashMap<Class<?>, CopyOnWriteArrayList<OnEntityChangeListener<?>>>`.
   * `CopyOnWriteArrayList` ensures safe iteration while listeners may be added/removed concurrently.
2. **Room’s Internal Thread‑Safety**
   * Room creates a **singleton SQLite connection pool** per `AppDatabase` instance. Each DAO call is executed on the calling thread; SQLite’s own connection pool serialises write transactions while allowing concurrent reads.
3. **LiveData**
   * DAO methods returning `LiveData<T>` are observed on the main thread but the underlying query runs on a background executor managed by Room.
4. **Explicit Transactions**
   * `runInTransaction` guarantees that the supplied `Runnable` runs atomically on a single SQLite connection. Nested calls are safe because Room re‑uses the thread‑local transaction.

### Guarantees
* **Read‑Write Isolation** – SQLite serialises writes; readers see a consistent snapshot.
* **Observer Notification Order** – After a DAO operation completes, `DatabaseService` fires listener callbacks *synchronously* on the same thread that performed the write. Listeners should therefore avoid long‑running work or dispatch further background tasks.
* **No Shared Mutable State** – DAO objects are stateless; all mutable state lives inside the SQLite database and the thread‑safe listener map.

---

## 3. Connection Pooling & Transaction Safety

* **Connection Pool** – Room configures a pool sized to the number of CPU cores (default). Each thread acquiring a DB connection gets a pooled `SQLiteConnection`. This limits the number of concurrent write locks and prevents SQLite `database is locked` exceptions under normal load.
* **Batch Inserts** – DAO methods annotated with `@Insert(onConflict = REPLACE)` and accepting a `List<>` are executed inside a single transaction automatically by Room. For custom bulk operations, callers should wrap the calls with `DatabaseService.runInTransaction`.
* **Foreign‑Key Cascades** – The schema defines `ON DELETE CASCADE` for dependent tables (e.g., `ArticleEntity` → `SourceEntity`). This ensures referential integrity without extra application logic.
* **EAV Property Table** – `PropertyEntity` offers dynamic attributes. Indexes on `(entity_type, entity_id, property_key)` provide efficient look‑ups even under concurrent access.

---

## 4. Recommendations
* Prefer **single‑thread executor** per import session (instead of per‑feed) to limit thread churn.
* Use **`runInTransaction`** for any bulk DAO operation that spans multiple tables (e.g., inserting a source **and** its associated articles).
* Consider **off‑loading listener callbacks** to a dedicated dispatcher if listeners perform heavy work.
* Monitor SQLite connection pool metrics (available via `RoomDatabase.getOpenHelper().getWritableDatabase().getConnectionPool()`) in performance profiling.

---

*Document generated by the Architecture Engineer on 2026‑08‑19.*
