# RssFeedParser

> **Reference** – Streaming parser that converts an RSS/Atom XML feed into a list of `ArticleEntity` objects.

## Overview
`RssFeedParser` reads an `InputStream` representing an RSS or Atom feed and extracts the most relevant fields for each item/entry:
* title
* link (or GUID when the link is missing)
* description / summary
* author (fallback to "RSS Feed")
* publication timestamp (defaults to the current time if not provided)

The parser returns an immutable `List<ArticleEntity>` ready for persistence.

## Primary API
```java
@NonNull
public List<ArticleEntity> parseFeedItems(@NonNull InputStream inputStream,
                                         @NonNull String sourceId) throws Exception
```
* **Parameters**
  * `inputStream` – Raw XML content of the feed.
  * `sourceId` – Identifier of the `SourceEntity` the feed belongs to (used when constructing `ArticleEntity`).
* **Returns** – Unmodifiable list of parsed articles.

## Parsing Logic (high‑level)
```mermaid
stateDiagram-v2
    [*] --> Init
    Init --> Loop
    Loop: while (!END_DOCUMENT) {
        if (START_TAG && (item||entry)) startItem
        if (START_TAG && inItem) readTag
        if (END_TAG && (item||entry)) finishItem
    }
    finishItem --> AddArticle
    AddArticle --> Loop
    Loop --> [*]
```
* Detects `<item>` (RSS) or `<entry>` (Atom) tags to start a new article record.
* Within an item, reads `title`, `link`, `guid`/`id`, `description`/`summary`/`content`, and `author`/`dc:creator`.
* If `link` is missing, falls back to the GUID; if both are missing, generates a synthetic ID.
* Strips HTML tags from the description for the plain‑text `contentSnippet` field.

## Error Resilience
* All parsing exceptions are caught and logged at `FINE`/`SEVERE` levels; the method returns whatever articles have been successfully parsed up to the point of failure.
* `safeNextText` protects against malformed XML by returning an empty string on any parsing error.

## Interaction Points
* **RssFetchWorker** – Instantiates `RssFeedParser` inside `fetchAndSeedSource` to obtain article objects.
* **DatabaseService** – Persists the resulting `ArticleEntity` objects.
* **Logging** – Detailed logs include the count of extracted articles and any parsing failures.

---
*This file is a **Reference** document, adhering to the Diátaxis framework, providing a clear contract for developers.*