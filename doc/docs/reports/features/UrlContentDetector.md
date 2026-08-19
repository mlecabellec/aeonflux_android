# UrlContentDetector

> **Reference** – Utility class for classifying a URL's media type.

## Overview
`UrlContentDetector` provides a two‑tier classification of content reachable via a URL. It is used throughout the app to decide how to handle a link (audio playback, video streaming, or generic web view).

## Media Types
```java
public enum MediaType {
    AUDIO,
    VIDEO,
    GENERIC_WEBSITE
}
```
* **AUDIO** – URLs ending with common audio extensions or containing typical audio path fragments.
* **VIDEO** – URLs ending with common video extensions or pointing to known video platforms (YouTube, Vimeo, …).
* **GENERIC_WEBSITE** – Anything else.

## Tier‑1 Synchronous Detection
```java
@NonNull
public static MediaType detectTier1(@Nullable String urlString)
```
* Performs cheap regex‑based checks on the URL string.
* Returns `AUDIO`, `VIDEO` or `GENERIC_WEBSITE` immediately.
* No network I/O.

## Tier‑2 Asynchronous Detection
```java
public static void detectMediaTypeAsync(@Nullable String urlString,
                                        @NonNull Callback callback)
```
* Calls `detectTier1` first. If the result is `GENERIC_WEBSITE`, a background **HTTP HEAD** request is issued.
* The `Content‑Type` header is inspected; `audio/*` maps to `AUDIO`, `video/*` to `VIDEO`.
* Result is delivered through the supplied `Callback` on the background executor thread.

## Usage Example
```java
UrlContentDetector.detectMediaTypeAsync(url, mediaType -> {
    switch (mediaType) {
        case AUDIO:   /* route to MediaPlayerEngine */
        case VIDEO:   /* route to VideoPlayer */
        case GENERIC_WEBSITE: /* open in WebView */
    }
});
```

## Threading Model
* A single‑threaded `ExecutorService` (`BACKGROUND_EXECUTOR`) guarantees ordered execution of background HEAD requests.
* Callbacks are invoked on the same background thread; UI code should dispatch to the main thread when needed.

## Logging
* Uses `java.util.logging.Logger` at `FINE` level for detailed tracing of detection steps and any network errors.

---
*Documentation follows the Diátaxis framework: this file is a **Reference** page describing the API contract and behaviour.*