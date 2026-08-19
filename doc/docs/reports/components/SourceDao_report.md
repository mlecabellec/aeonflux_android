# SourceDao Report

*Package*: `com.aeonflux.app.core.database.daos`

## Purpose
`SourceDao` provides Room‑based CRUD and query operations for `SourceEntity` objects, which represent RSS/Podcast sources configured by the user.

## Methods
| Signature | Return | Description |
|---|---|---|
| `List<SourceEntity> getAllSources()` | `List<SourceEntity>` | Retrieves every source ordered alphabetically by title.
| `LiveData<List<SourceEntity>> getAllSourcesLiveData()` | `LiveData` | Same as above but observable for UI.
| `SourceEntity getSourceById(String sourceId)` | `SourceEntity` | Finds a source by its primary‑key `id`.
| `List<SourceEntity> getSourcesByType(String sourceType)` | `List<SourceEntity>` | Filters sources by the `source_type` column.
| `void insertSource(SourceEntity source)` | `void` | Inserts or REPLACES a single source.
| `void insertSources(List<SourceEntity> sources)` | `void` | Bulk insert/replace.
| `void updateSource(SourceEntity source)` | `void` | Updates an existing row.
| `void deleteSource(SourceEntity source)` | `void` | Deletes the provided entity.
| `void deleteSourceById(String sourceId)` | `void` | Direct delete by primary key.
| `LiveData<List<com.aeonflux.app.core.database.models.SourceWithUnreadCount>> getSourcesWithUnreadCountLiveData()` | `LiveData` | Returns a view model that includes unread article count and timestamp of the latest article for each source.
| `List<...> getSourcesWithUnreadCountAlphabeticalAsc()` | `List` | Same view model sorted A‑Z.
| `List<...> getSourcesWithUnreadCountAlphabeticalDesc()` | `List` | Sorted Z‑A.
| `List<...> getSourcesWithUnreadCountLastFetchAsc()` | `List` | Sorted by `last_refreshed_at` ascending.
| `List<...> getSourcesWithUnreadCountLastFetchDesc()` | `List` | Sorted by `last_refreshed_at` descending.
| `List<...> getSourcesWithUnreadCountLastArticleAsc()` | `List` | Sorted by most recent article timestamp ascending.
| `List<...> getSourcesWithUnreadCountLastArticleDesc()` | `List` | Sorted by most recent article timestamp descending.
| `SourceEntity getSourceByUrl(String url)` | `SourceEntity` | Retrieves a source by its feed URL (unique).
| `List<SourceEntity> getSourcesDueForFetch(long currentTimestamp)` | `List<SourceEntity>` | Returns sources whose `next_fetch_timestamp` is in the past – useful for WorkManager triggers.
| `void deleteAllSources()` | `void` | Clears the entire table (admin/cleanup).

## Observations
* All write operations use `OnConflictStrategy.REPLACE`, guaranteeing idempotent upserts.
* The DAO mixes raw entity queries and a custom model `SourceWithUnreadCount` that aggregates data from the `articles` table via sub‑queries.
* LiveData variants enable UI layers to react automatically to database changes.
