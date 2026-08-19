# DAO Reports (core/database/daos)

## Summary
- **Description**: Data Access Objects (DAOs) define the SQL queries and CRUD operations for each entity in the Room database.
- **Key Classes**: `ArticleDao`, `SourceDao`, `LabelDao`, `KeywordDao`, `PropertyDao`, `SettingDao`, `SecretDao`.
- **Primary Responsibility**: Provide type‑safe, compile‑time‑checked access to the underlying SQLite tables, exposing both synchronous and LiveData reactive queries.

## Technical Detail
### ArticleDao
- Queries for articles by source, bookmarked, unread, and latest 100 entries.
- Supports insertion (replace), updates for read/bookmark/playback status, and deletions.
- Returns `LiveData<List<ArticleEntity>>` for UI observation.

### SourceDao (excerpt)
- Retrieves sources by id/url, all sources, and sources with unread article counts via a custom `SourceWithUnreadCount` view.
- Handles insertion, updates, and deletion with cascade effects on related articles.

### LabelDao & KeywordDao
- Simple CRUD for labels and keywords with unique name/keyword constraints.
- Provides methods to fetch all labels/keywords and to find by name/keyword.

### PropertyDao
- EAV model queries: fetch properties for an entity, get a specific property by key, bulk insert, update, delete.
- Allows deletion of all properties for a given entity type/id.

### SettingDao & SecretDao
- `SettingDao` manages key‑value configuration entries.
- `SecretDao` stores encrypted source secrets (delegated to `SourceSecretEntity`).

## Diagrams (PlantUML)
```plantuml
@startuml
interface ArticleDao {
  +List<ArticleEntity> getArticlesForSource(String sourceId)
  +LiveData<List<ArticleEntity>> getArticlesForSourceLiveData(String sourceId)
  +LiveData<List<ArticleEntity>> getAllArticlesLiveData()
  +ArticleEntity getArticleById(String articleId)
  +void insertArticle(ArticleEntity)
  +void updateArticle(ArticleEntity)
  +void deleteArticle(ArticleEntity)
}

interface SourceDao {
  +SourceEntity getSourceById(String id)
  +SourceEntity getSourceByUrl(String url)
  +List<SourceEntity> getAllSources()
  +void insertSource(SourceEntity)
  +void updateSource(SourceEntity)
  +void deleteSource(SourceEntity)
}

interface PropertyDao {
  +List<PropertyEntity> getPropertiesForEntity(String type, String id)
  +PropertyEntity getProperty(String type, String id, String key)
  +void insertProperty(PropertyEntity)
  +void deleteProperty(PropertyEntity)
}
@enduml
```