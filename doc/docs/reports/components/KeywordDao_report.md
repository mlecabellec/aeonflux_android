# KeywordDao Report

*Package*: `com.aeonflux.app.core.database.daos`

## Purpose
`KeywordDao` handles CRUD for `KeywordEntity` objects and manages the many‑to‑many relationship between articles and keywords via the cross‑reference table `article_keywords`.

## Methods
| Signature | Return | Description |
|---|---|---|
| `List<KeywordEntity> getAllKeywords()` | `List<KeywordEntity>` | Retrieves every keyword ordered alphabetically.
| `KeywordEntity getKeywordById(String id)` | `KeywordEntity` | Finds a keyword by primary key.
| `KeywordEntity getKeywordByValue(String keyword)` | `KeywordEntity` | Looks up a keyword by its textual value.
| `void insertKeyword(KeywordEntity keyword)` | `void` | Inserts or REPLACES a single keyword.
| `void insertArticleKeywordCrossRef(ArticleKeywordCrossRef crossRef)` | `void` | Upserts a single link between an article and a keyword.
| `void insertArticleKeywordCrossRefs(List<ArticleKeywordCrossRef> crossRefs)` | `void` | Bulk upsert of article‑keyword links.
| `List<KeywordEntity> getKeywordsForArticle(String articleId)` | `List<KeywordEntity>` | Returns all keywords attached to a given article via an inner join.
| `void deleteKeyword(KeywordEntity keyword)` | `void` | Deletes the keyword entity.
| `void deleteArticleKeywordCrossRef(String articleId, String keywordId)` | `void` | Removes a specific article‑keyword association.
| `void deleteAllKeywordsForArticle(String articleId)` | `void` | Clears all keyword links for an article.

## Observations
* The DAO does not expose LiveData; callers typically query synchronously and wrap results in UI‑friendly structures.
* All insert operations use `OnConflictStrategy.REPLACE`, ensuring that re‑adding an existing link updates it.
