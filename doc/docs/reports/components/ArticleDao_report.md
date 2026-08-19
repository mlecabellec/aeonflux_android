# ArticleDao Report

*Package*: `com.aeonflux.app.core.database.daos`

## Purpose
`ArticleDao` manages persistence of `ArticleEntity` objects – the core content items (articles, podcast episodes) fetched from sources.

## Methods
| Signature | Return | Description |
|---|---|---|
| `List<ArticleEntity> getArticlesForSource(String sourceId)` | `List<ArticleEntity>` | Retrieves all articles belonging to a source, newest first.
| `LiveData<List<ArticleEntity>> getArticlesForSourceLiveData(String sourceId)` | `LiveData` | Same as above but observable for UI.
| `LiveData<List<ArticleEntity>> getAllArticlesLiveData()` | `LiveData` | Streams the most recent 100 articles across all sources.
| `ArticleEntity getArticleById(String articleId)` | `ArticleEntity` | Finds a single article by its primary key.
| `List<ArticleEntity> getBookmarkedArticles()` | `List<ArticleEntity>` | Returns articles flagged with `is_bookmarked = 1`.
| `List<ArticleEntity> getUnreadArticles()` | `List<ArticleEntity>` | Returns articles where `is_read = 0`.
| `void insertArticle(ArticleEntity article)` | `void` | Inserts or REPLACES a single article.
| `void insertArticles(List<ArticleEntity> articles)` | `void` | Bulk upsert.
| `void updateArticle(ArticleEntity article)` | `void` | Updates an existing row.
| `void updateReadStatus(String articleId, int isRead)` | `void` | Sets `is_read` flag.
| `void updateBookmarkStatus(String articleId, int isBookmarked)` | `void` | Sets `is_bookmarked` flag.
| `void updatePlaybackPosition(String articleId, long positionMs)` | `void` | Stores playback progress for podcasts.
| `void deleteArticle(ArticleEntity article)` | `void` | Deletes the supplied entity.
| `void deleteArticleById(String articleId)` | `void` | Direct delete by primary key.
| `void deleteArticlesForSource(String sourceId)` | `void` | Removes all articles belonging to a source (e.g., when unsubscribing).

## Observations
* Most queries are ordered by `published_at DESC` to show newest content first.
* The DAO does not expose reactive streams for bookmarks/unread; callers must filter the LiveData list.
* Write operations use `OnConflictStrategy.REPLACE` ensuring idempotent upserts.
