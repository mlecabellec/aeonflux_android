# Entity Reports (core/database/entities)

## Summary
- **Description**: Room entity definitions representing the persistent data model for sources, articles, labels, keywords, properties, settings, and encrypted secrets.
- **Key Classes**: `SourceEntity`, `ArticleEntity`, `LabelEntity`, `KeywordEntity`, `PropertyEntity`, `SettingEntity`, `SourceSecretEntity`, `ArticleLabelCrossRef`, `ArticleKeywordCrossRef`.
- **Primary Responsibility**: Define table schemas, relationships (foreign keys, indices), and provide default constructors for Room. They model the domain objects used throughout the application.

## Technical Detail
### SourceEntity
- Fields: `id`, `url`, `title`, `description`, `iconUrl`, `label`, `sourceType`, `refreshIntervalMinutes`, `lastRefreshedAt`, `isContributedToGae`, `cronExpression`, `lastFetchStatus`, `nextFetchTimestamp`.
- Primary key: `id`.
- Indices on `source_type` and `label`.
- Stores configuration for each feed/source.

### ArticleEntity
- Fields include identifiers, content, metadata, media playback info, cache paths, AI summary, and transcript.
- Foreign key to `SourceEntity` (`source_id`).
- Indices on `source_id` and `published_at`.
- Manages article/podcast items.

### LabelEntity
- Primary key `id`, unique `name` (indexed), and color.
- Used for user/AI tagging of articles.

### KeywordEntity
- Primary key `id`, unique `keyword`.
- Represents extracted terms for search/AI.

### PropertyEntity (EAV model)
- Auto‑generated primary key `id`.
- Columns: `entity_type`, `entity_id`, `property_key`, `property_value`, `data_type`.
- Unique composite index on (`entity_type`,`entity_id`,`property_key`).
- Enables dynamic extensibility of any entity.

### SettingEntity
- Simple key‑value store (`key` as PK, `value`).
- Stores application configuration.

### SourceSecretEntity
- Composite primary key (`source_id`,`secret_key`).
- Stores encrypted credentials with `encryptedValue` and `iv`.
- Foreign key to `SourceEntity`.

### Cross‑Reference Tables
- `ArticleLabelCrossRef` and `ArticleKeywordCrossRef` implement many‑to‑many relationships between articles and labels/keywords using composite primary keys and cascade deletes.

## Diagrams (PlantUML)
```plantuml
@startuml
entity SourceEntity {
  * id : String <<PK>>
  --
  url : String
  title : String
  sourceType : String
}

entity ArticleEntity {
  * id : String <<PK>>
  --
  sourceId : String <<FK>>
  title : String
  publishedAt : long
  isRead : int
  isBookmarked : int
}

entity LabelEntity {
  * id : String <<PK>>
  --
  name : String <<unique>>
}

entity KeywordEntity {
  * id : String <<PK>>
  --
  keyword : String <<unique>>
}

entity ArticleLabelCrossRef {
  * article_id : String <<FK>>
  * label_id : String <<FK>>
}

entity ArticleKeywordCrossRef {
  * article_id : String <<FK>>
  * keyword_id : String <<FK>>
}

SourceEntity "1" -- "*" ArticleEntity : contains >
ArticleEntity "*" -- "*" LabelEntity : labeled via > ArticleLabelCrossRef
ArticleEntity "*" -- "*" KeywordEntity : keywords via > ArticleKeywordCrossRef
@enduml
```