# LabelDao Report

*Package*: `com.aeonflux.app.core.database.daos`

## Purpose
`LabelDao` manages CRUD for `LabelEntity` objects and the many‑to‑many relationship between articles and user‑defined labels via the `article_labels` cross‑reference table.

## Methods
| Signature | Return | Description |
|---|---|---|
| `List<LabelEntity> getAllLabels()` | `List<LabelEntity>` | Retrieves all label rows ordered alphabetically by name.
| `LiveData<List<LabelEntity>> getAllLabelsLiveData()` | `LiveData` | Same as above but observable for UI layers.
| `LabelEntity getLabelById(String id)` | `LabelEntity` | Finds a label by its primary‑key `id`.
| `LabelEntity getLabelByName(String name)` | `LabelEntity` | Looks up a label by its unique name.
| `void insertLabel(LabelEntity label)` | `void` | Inserts or REPLACES a single label.
| `void updateLabel(LabelEntity label)` | `void` | Updates an existing label row.
| `void insertArticleLabelCrossRef(ArticleLabelCrossRef crossRef)` | `void` | Upserts a link between an article and a label.
| `List<LabelEntity> getLabelsForArticle(String articleId)` | `List<LabelEntity>` | Returns all labels attached to the given article via an inner join.
| `void deleteLabel(LabelEntity label)` | `void` | Deletes the supplied label entity.
| `void deleteArticleLabelCrossRef(String articleId, String labelId)` | `void` | Removes a specific article‑label association.
| `void deleteAllLabelsForArticle(String articleId)` | `void` | Clears all label links for an article.

## Observations
* The DAO provides both synchronous list returns and `LiveData` streams for reading, enabling UI components to react to changes.
* All insert/upsert operations use `OnConflictStrategy.REPLACE`, guaranteeing idempotent writes.
