# Data Layer Audit Report (v2)

## 1. Entity Schemas

### `SourceEntity` (`sources` table)
| Column | Type | Constraints |
|--------|------|-------------|
| `id` | `String` | Primary Key, Non‑null |
| `url` | `String` | Non‑null |
| `title` | `String` | Non‑null |
| `description` | `String` | nullable |
| `icon_url` | `String` | nullable |
| `label` | `String` | nullable |
| `source_type` | `String` | Non‑null (e.g. `RSS`, `PODCAST`, `BLUESKY`) |
| `refresh_interval_minutes` | `int` | default `60` |
| `last_refreshed_at` | `Long` | nullable |
| `is_contributed_to_gae` | `int` | default `0` |
| `cron_expression` | `String` | nullable |
| `last_fetch_status` | `String` | nullable |
| `next_fetch_timestamp` | `Long` | nullable |

### `ArticleEntity` (`articles` table)
| Column | Type | Constraints |
|--------|------|-------------|
| `id` | `String` | Primary Key, Non‑null |
| `source_id` | `String` | Foreign Key → `SourceEntity.id`, Non‑null, `ON DELETE CASCADE` |
| `guid` | `String` | Non‑null |
| `title` | `String` | Non‑null |
| `content_raw` | `String` | nullable |
| `content_cleaned` | `String` | nullable |
| `author` | `String` | nullable |
| `published_at` | `long` | indexed |
| `url` | `String` | Non‑null |
| `is_read` | `int` | default `0` |
| `is_new` | `int` | default `1` |
| `is_bookmarked` | `int` | default `0` |
| `media_url` | `String` | nullable |
| `media_duration_ms` | `Long` | nullable |
| `playback_position_ms` | `long` | default `0` |
| `is_downloaded` | `int` | default `0` |
| `local_media_path` | `String` | nullable |
| `cached_html_path` | `String` | nullable |
| `ai_summary` | `String` | nullable |
| `transcript_text` | `String` | nullable |

### `LabelEntity` (`labels` table)
| Column | Type | Constraints |
|--------|------|-------------|
| `id` | `String` | Primary Key, Non‑null |
| `name` | `String` | Non‑null, Unique index |
| `color` | `String` | nullable |

### `KeywordEntity` (`keywords` table)
| Column | Type | Constraints |
|--------|------|-------------|
| `id` | `String` | Primary Key, Non‑null |
| `keyword` | `String` | Non‑null, Unique index |

### `SettingEntity` (`settings` table)
| Column | Type | Constraints |
|--------|------|-------------|
| `key` | `String` | Primary Key, Non‑null |
| `value` | `String` | nullable |

### `PropertyEntity` (`properties` table)
| Column | Type | Constraints |
|--------|------|-------------|
| `id` | `long` | Auto‑generated Primary Key |
| `entity_type` | `String` | Non‑null (e.g. `SOURCE`, `ARTICLE`, `KEYWORD`, `LABEL`) |
| `entity_id` | `String` | Non‑null |
| `property_key` | `String` | Non‑null |
| `property_value` | `String` | nullable |
| `data_type` | `String` | Non‑null (e.g. `STRING`, `INTEGER`, `BOOLEAN`, `DOUBLE`) |
| **Unique Index** on (`entity_type`, `entity_id`, `property_key`) |

### `ArticleLabelCrossRef` (`article_labels` table)
| Column | Type | Constraints |
|--------|------|-------------|
| `article_id` | `String` | Primary Key part, Foreign Key → `ArticleEntity.id`, `ON DELETE CASCADE` |
| `label_id` | `String` | Primary Key part, Foreign Key → `LabelEntity.id`, `ON DELETE CASCADE` |

### `ArticleKeywordCrossRef` (`article_keywords` table)
| Column | Type | Constraints |
|--------|------|-------------|
| `article_id` | `String` | Primary Key part, Foreign Key → `ArticleEntity.id`, `ON DELETE CASCADE` |
| `keyword_id` | `String` | Primary Key part, Foreign Key → `KeywordEntity.id`, `ON DELETE CASCADE` |

### `SourceSecretEntity` (`source_secrets` table)
| Column | Type | Constraints |
|--------|------|-------------|
| `source_id` | `String` | Primary Key part, Foreign Key → `SourceEntity.id`, `ON DELETE CASCADE` |
| `secret_key` | `String` | Primary Key part |
| `encrypted_value` | `String` | Non‑null |
| `iv` | `String` | Non‑null |

---
## 2. DAO Method Catalog

### `SourceDao`
| Method | Return | Purpose |
|--------|--------|---------|
| `getAllSources()` | `List<SourceEntity>` | Fetch all sources ordered by title |
| `getAllSourcesLiveData()` | `LiveData<List<SourceEntity>>` | Same as above but observable |
| `getSourceById(String)` | `SourceEntity` | Lookup by primary key |
| `getSourcesByType(String)` | `List<SourceEntity>` | Filter by `source_type`
| `insertSource(SourceEntity)` | `void` | Insert/replace a single source |
| `insertSources(List<SourceEntity>)` | `void` | Bulk insert/replace |
| `updateSource(SourceEntity)` | `void` | Update fields of an existing source |
| `deleteSource(SourceEntity)` | `void` | Delete by entity instance |
| `deleteSourceById(String)` | `void` | Delete by primary key |
| `getSourcesWithUnreadCountLiveData()` | `LiveData<List<SourceWithUnreadCount>>` | Retrieves sources enriched with unread article count & last article timestamp (used by UI) |
| `getSourcesDueForFetch(long)` | `List<SourceEntity>` | Sources whose `next_fetch_timestamp` is in the past |
| `deleteAllSources()` | `void` | Truncate table |

### `ArticleDao`
| Method | Return | Purpose |
|--------|--------|---------|
| `getArticlesForSource(String)` | `List<ArticleEntity>` | Articles of a source, newest first |
| `getArticlesForSourceLiveData(String)` | `LiveData<List<ArticleEntity>>` | Same, observable |
| `getAllArticlesLiveData()` | `LiveData<List<ArticleEntity>>` | All articles, limited to 100 newest |
| `getArticleById(String)` | `ArticleEntity` | Lookup by PK |
| `getBookmarkedArticles()` | `List<ArticleEntity>` | All bookmarked articles |
| `getUnreadArticles()` | `List<ArticleEntity>` | All unread articles |
| `insertArticle(ArticleEntity)` | `void` | Insert/replace a single article |
| `insertArticles(List<ArticleEntity>)` | `void` | Bulk insert/replace |
| `updateArticle(ArticleEntity)` | `void` | Full entity update |
| `updateReadStatus(String, int)` | `void` | Toggle `is_read` flag |
| `updateBookmarkStatus(String, int)` | `void` | Toggle `is_bookmarked` flag |
| `updatePlaybackPosition(String, long)` | `void` | Persist playback cursor |
| `deleteArticle(ArticleEntity)` | `void` | Delete by instance |
| `deleteArticleById(String)` | `void` | Delete by PK |
| `deleteArticlesForSource(String)` | `void` | Cascade delete all articles of a source |

### `LabelDao`
| Method | Return | Purpose |
|--------|--------|---------|
| `getAllLabels()` | `List<LabelEntity>` | All labels ordered by name |
| `getAllLabelsLiveData()` | `LiveData<List<LabelEntity>>` | Observable version |
| `getLabelById(String)` | `LabelEntity` | Lookup by PK |
| `getLabelByName(String)` | `LabelEntity` | Lookup by unique name |
| `insertLabel(LabelEntity)` | `void` | Insert/replace |
| `updateLabel(LabelEntity)` | `void` | Update |
| `insertArticleLabelCrossRef(ArticleLabelCrossRef)` | `void` | Link article ↔ label |
| `getLabelsForArticle(String)` | `List<LabelEntity>` | Resolve many‑to‑many labels for an article |
| `deleteLabel(LabelEntity)` | `void` | Delete label entity |
| `deleteArticleLabelCrossRef(String, String)` | `void` | Remove single link |
| `deleteAllLabelsForArticle(String)` | `void` | Remove all label links for an article |

### `KeywordDao`
| Method | Return | Purpose |
|--------|--------|---------|
| `getAllKeywords()` | `List<KeywordEntity>` | All keywords ordered alphabetically |
| `getKeywordById(String)` | `KeywordEntity` | Lookup by PK |
| `getKeywordByValue(String)` | `KeywordEntity` | Lookup by keyword string |
| `insertKeyword(KeywordEntity)` | `void` | Insert/replace |
| `insertArticleKeywordCrossRef(ArticleKeywordCrossRef)` | `void` | Link article ↔ keyword |
| `insertArticleKeywordCrossRefs(List<ArticleKeywordCrossRef>)` | `void` | Bulk link creation |
| `getKeywordsForArticle(String)` | `List<KeywordEntity>` | Resolve many‑to‑many keywords for an article |
| `deleteKeyword(KeywordEntity)` | `void` | Delete keyword entity |
| `deleteArticleKeywordCrossRef(String, String)` | `void` | Remove single link |
| `deleteAllKeywordsForArticle(String)` | `void` | Remove all keyword links for an article |

### `PropertyDao`
| Method | Return | Purpose |
|--------|--------|---------|
| `getPropertiesForEntity(String, String)` | `List<PropertyEntity>` | Retrieve dynamic properties for a given entity type/id |
| `getProperty(String, String, String)` | `PropertyEntity` | Retrieve a specific property by key |
| `insertProperty(PropertyEntity)` | `void` | Insert/replace a single property |
| `insertProperties(List<PropertyEntity>)` | `void` | Bulk insert/replace |
| `updateProperty(PropertyEntity)` | `void` | Update existing property |
| `deleteProperty(PropertyEntity)` | `void` | Delete by instance |
| `deleteProperty(String, String, String)` | `void` | Delete by composite key (entity_type, entity_id, property_key) |
| `deleteAllPropertiesForEntity(String, String)` | `void` | Remove all dynamic properties for an entity |

### `SettingDao`
| Method | Return | Purpose |
|--------|--------|---------|
| `getAllSettings()` | `List<SettingEntity>` | All key‑value settings |
| `getAllSettingsLiveData()` | `LiveData<List<SettingEntity>>` | Observable version |
| `getSetting(String)` | `SettingEntity` | Lookup by key |
| `insertSetting(SettingEntity)` | `void` | Insert/replace |
| `deleteSetting(SettingEntity)` | `void` | Delete by entity |
| `deleteSetting(String)` | `void` | Delete by key |

### `SecretDao`
| Method | Return | Purpose |
|--------|--------|---------|
| `getSecretsForSource(String)` | `List<SourceSecretEntity>` | All encrypted secrets belonging to a source |
| `getSecret(String, String)` | `SourceSecretEntity` | Retrieve a specific secret by key |
| `insertSecret(SourceSecretEntity)` | `void` | Store/replace secret |
| `deleteSecret(SourceSecretEntity)` | `void` | Delete by entity |
| `deleteSecret(String, String)` | `void` | Delete specific secret key |
| `deleteAllSecretsForSource(String)` | `void` | Remove all secrets for a source |

---
## 3. Access Patterns & Recommendations
* **Read‑Heavy Paths** – Most UI lists (sources, articles, labels, keywords) expose `LiveData` variants for reactive updates. This aligns with MVVM expectations.
* **Bulk Inserts** – `insertSources`, `insertArticles`, `insertProperties`, `insertArticleKeywordCrossRefs` should be called inside a single transaction (Room does this automatically for `@Insert` batch) to minimise I/O.
* **Cascade Deletions** – Foreign‑key cascades ensure referential integrity when a source is removed; related articles, secrets, and cross‑refs are automatically cleaned.
* **EAV Properties** – `PropertyEntity` offers runtime extensibility; consider indexing `entity_type` + `entity_id` for frequent look‑ups.
* **Performance** – Queries that count unread articles (`SourceWithUnreadCount` views) use sub‑queries; if latency becomes an issue, materialise a lightweight view or cache the count in the `SourceEntity`.

---
## 4. Diagram
The accompanying PlantUML diagram (`data_layer.puml`) visualises the entities and their DAO relationships.

*Generated on ${new Date().toISOString().split('T')[0]}*
