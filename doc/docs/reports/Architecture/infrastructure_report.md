# Infrastructure Report

## Overview
This report documents the core infrastructure components located under `app/src/main/java/com/aeonflux/app/core/` that provide system‑wide services such as cryptography, OPML handling, and media‑type detection. The focus is on the following sub‑packages:

* `core.security` – `CryptographyManager`
* `core.opml` – `OpmlParser`, `OpmlTreeFlattener`, `OpmlExporter`
* `core.util` – `UrlContentDetector`

Each component is audited for responsibilities, public API surface, security considerations, and integration points.

---

## 1. CryptographyManager (`core.security`)

**Purpose**: Provides AES‑256‑GCM symmetric encryption/decryption for storing sensitive data (e.g., user tokens, API keys) within the Android application.

### Key Design Points
| Aspect | Detail |
|---|---|
| **Key Storage** | Attempts to retrieve a master key from AndroidKeyStore (`AeonFluxMasterKey`). If unavailable (e.g., unit‑test environment), falls back to a randomly generated 256‑bit key held in memory for the lifetime of the manager instance.
| **Algorithm** | `AES/GCM/NoPadding` with a 12‑byte IV and 128‑bit authentication tag.
| **API** | `encrypt(String plainText): EncryptedData` – returns base64‑encoded ciphertext + IV. `decrypt(String base64Ciphertext, String base64Iv): String` – reverses the operation.
| **Thread‑Safety** | Instance methods are stateless beyond the secret key; safe for concurrent use assuming the underlying `Cipher` is created per call.
| **Fallback** | For JVM tests a `SecretKey` can be injected via the second constructor.
| **Error Handling** | Wraps all cryptographic exceptions in `IllegalStateException` to surface fatal configuration errors.

### Security Review
* **Key Persistence** – The fallback key is purely in‑memory; it is not persisted to disk, which aligns with testing requirements but would be insecure for production if the AndroidKeyStore is unavailable. Production builds must ensure the provider is present.
* **IV Generation** – Uses `SecureRandom` per encryption, fulfilling the uniqueness requirement for GCM.
* **Base64 Compatibility** – Provides dual implementation (Android `Base64` and JDK `Base64`) for cross‑environment compatibility.
* **Potential Improvements** – Consider exposing a method to rotate the master key and re‑encrypt stored payloads.

---

## 2. OPML Processing (`core.opml`)

### 2.1 OpmlParser
* Parses an `InputStream` containing OPML XML into a list of top‑level `OpmlItem` objects.
* Utilises Android’s `XmlPullParser` for low‑memory streaming parsing.
* Handles multiple OPML versions (1.0‑2.0) and tolerant attribute naming (`xmlUrl` vs `xmlurl`).
* Logs at `FINE`/`INFO` levels and re‑throws parsing/IO exceptions for caller handling.

### 2.2 OpmlTreeFlattener
* Recursively walks the hierarchical `OpmlItem` tree produced by `OpmlParser` to produce a flat list of feed entries while preserving category context.
* Constructs new `OpmlItem` instances for each detected feed with resolved category information.
* Defensive null checks and logging for robustness.

### 2.3 OpmlExporter
* Serialises a map of category ➜ list of `SourceEntity` (Room DB model) into OPML 2.0 XML.
* Generates the `<head>` with a static title and iterates categories, optionally nesting feeds under `<outline>` elements representing categories.
* Uses Android `XmlSerializer`. Writes UTF‑8 bytes to the supplied `OutputStream`.
* Provides extensive logging for empty categories, malformed entities, and overall export statistics.

### Integration Flow
1. **Import** – `OpmlParser` reads an OPML file → list of `OpmlItem`.
2. **Flatten** – `OpmlTreeFlattener` converts nested outlines into a flat feed list with category strings.
3. **Persist** – Application code transforms the flat list into `SourceEntity` objects stored via Room.
4. **Export** – `OpmlExporter` takes the grouped `SourceEntity` map and writes back to OPML for user export.

### Observations
* The parser and exporter are symmetric, supporting round‑trip import/export without data loss.
* No explicit validation of URLs; callers should verify feed URLs before persisting.
* Error handling propagates exceptions, allowing UI layers to surface import failures.

---

## 3. URL Content Detection (`core.util`)

**Class**: `UrlContentDetector`

### Functionality
* **Tier‑1** – Synchronous regex‑based detection of common audio/video file extensions and known host patterns. Returns `MediaType.AUDIO`, `MediaType.VIDEO`, or `MediaType.GENERIC_WEBSITE`.
* **Tier‑2** – Asynchronous HTTP `HEAD` request when Tier‑1 yields `GENERIC_WEBSITE`. Inspects the `Content‑Type` response header to classify as audio/video.
* Uses a single‑threaded `ExecutorService` for background work and a simple callback interface.

### Design Considerations
* **Performance** – Tier‑1 provides fast, CPU‑only classification; Tier‑2 incurs network latency but only if needed.
* **Extensibility** – Patterns are hard‑coded; adding new media types would require code changes.
* **Error Resilience** – Network errors are logged at `FINE` and fallback to `GENERIC_WEBSITE`.
* **Thread Management** – Executor is never shut down; the process relies on JVM termination to clean up. May consider a shared executor pool.

---

## 4. Summary of Infrastructure Landscape

| Component | Package | Primary Responsibility | Public API | Security / Robustness |
|---|---|---|---|---|
| `CryptographyManager` | `core.security` | Secure symmetric encryption for app data | `encrypt`, `decrypt`, constructors | Uses AndroidKeyStore when available; fallback key in‑memory only for testing. |
| `OpmlParser` / `OpmlTreeFlattener` / `OpmlExporter` | `core.opml` | Import, flatten, export OPML subscription lists | `parse`, `extractAllFeeds`, `export` | Streaming XML parsing, safe attribute handling, extensive logging. |
| `UrlContentDetector` | `core.util` | Detect media type of URLs (audio/video/website) | `detectTier1`, `detectMediaTypeAsync` | Regex + optional HEAD request; graceful degradation on errors. |

These utilities form the backbone of the app’s infrastructure: secure storage, feed subscription interchange, and media‑type awareness for downstream processing (audio playback, download scheduling, etc.).

---

## 5. Recommendations
1. **Key Management** – Ensure production builds guarantee the presence of AndroidKeyStore. Consider adding a fallback that stores the key encrypted with a device‑specific credential rather than in‑memory only.
2. **OPML Validation** – Introduce URL validation when parsing feeds to reject malformed or insecure URLs before persisting.
3. **UrlContentDetector Executor** – Switch to a shared thread pool (`Executors.newCachedThreadPool()`) and provide a shutdown hook to avoid thread leaks.
4. **Unit‑Test Coverage** – Add tests exercising encryption round‑trip with the fallback key and OPML import/export symmetry.
5. **Documentation** – Generate PlantUML component diagrams summarising the relationships (cryptography ↔ storage, OPML ↔ database, detector ↔ network layer) and include them in `doc/docs/reports/Architecture`.

*Prepared by the Architecture subsystem on 2026‑08‑19.*
