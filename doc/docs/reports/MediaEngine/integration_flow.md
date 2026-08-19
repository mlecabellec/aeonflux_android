# Media Engine Integration Flow

## Overview
This document describes the end‑to‑end interaction lifecycle between the **UI layer** (`AudioPlaybackActivity`), the **data persistence layer** (`DatabaseService` / `SourceRepository`), and the **audio engine** (`MediaPlayerEngine`, `WhisperTranscriptEngine`). It focuses on how playback state and real‑time transcription are synchronised and persisted.

---

## 1. Key Components
| Layer | Component | Responsibility |
|-------|-----------|-----------------|
| UI    | `AudioPlaybackActivity` | Handles user input, updates UI widgets, registers a `PlayerEngine.PlayerListener` and a `WhisperTranscriptEngine` instance. |
| Data  | `DatabaseService` (exposed via `SourceRepository` façade) | Centralised CRUD service for Room entities (`ArticleEntity`, `SourceEntity`, …). Provides observer callbacks (`OnEntityChangeListener`). |
| Audio Engine | `MediaPlayerEngine` (implements `PlayerEngine`) | Wraps `android.media.MediaPlayer`, exposes playback controls and a listener interface for lifecycle events. |
| Transcription | `WhisperTranscriptEngine` (C++ + JNI) | Extracts PCM chunks, runs VAD, calls native Whisper model and returns a list of `AudioTranscriptLine`. |

---

## 2. Playback Lifecycle (Play button click)
1. **User clicks Play/Pause** – `AudioPlaybackActivity.togglePlayPause()` is invoked.
2. The activity calls `playerEngine.play()` or `playerEngine.pause()`.
3. `MediaPlayerEngine` changes the underlying `MediaPlayer` state and, if playing, invokes the registered `PlayerListener.onPrepared()` **once** when the media is ready (first preparation).
4. In `onPrepared()` the activity:
   - Calls `updatePlayPauseButtonLabel()`.
   - Starts the UI progress updater (`uiHandler.post(progressUpdater)`).
   - Triggers `updateTranscriptDisplay()` – this is the entry point for the transcription pipeline.
5. The UI also receives `onCompletion()` and `onError()` callbacks to update button state and surface notifications.

**Internal messaging / callbacks**:
- `PlayerEngine.setListener(PlayerListener)` – registers the activity.
- `PlayerListener` methods (`onPrepared`, `onCompletion`, `onError`, `onBufferingUpdate`).
- SeekBar listener (`onProgressChanged`, `onStopTrackingTouch`) that calls `playerEngine.seekTo()` and optionally `whisperEngine.cancelCurrentTranscription()`.

---

## 3. Data Fetch (Source / Article retrieval)
*When the activity is created*:
1. `AudioPlaybackActivity.handleAudioIntent()` extracts the `audioUrl` and `audioTitle` from the incoming intent.
2. The activity can query the `DatabaseService` (through a repository façade) for the corresponding `ArticleEntity` via `databaseService.getArticleById(id)` to obtain persisted metadata such as `transcriptText`, `playbackPositionMs`, etc.
3. If a saved `playbackPositionMs` exists, the UI seeks to that position after the player is prepared.

---

## 4. Transcription Pipeline (Real‑time feedback loop)
1. `updateTranscriptDisplay(startOffsetMs)` is called (initially with `0`).
2. **Engine initialisation** – `whisperEngine.initEngine(context)` is performed during `setupKaraokeTranscriptView()`.
3. `whisperEngine.isEnabled()` guards the pipeline. When enabled:
   - A **loading placeholder** line is shown.
   - A background task (`bgExecutor`) invokes `whisperEngine.generateTranscriptForAudio(...)`.
4. Inside `WhisperTranscriptEngine.generateTranscriptForAudio`:
   - VAD segments are produced via `silenceDetector.detectSentencesAndSplit`.
   - For each segment (max 30) the engine extracts PCM via `PcmAudioExtractor` and calls `WhisperNativeBridge.transcribePcm`.
   - The resulting `AudioTranscriptLine` objects are sent back via the `SegmentCallback`.
5. The callback posts UI updates on the main thread, updating the `TranscriptAdapter`.
6. **Cancellation** – seeking or disabling transcription sets `whisperEngine.cancelCurrentTranscription()`, which flips `isCancelled` and aborts further segment processing.

---

## 5. Persistence of Transcription State
`ArticleEntity` contains a `transcript_text` column (`transcriptText`). The intended persistence flow is:
1. After each segment is decoded, the activity can **aggregate** the lines into a single transcript string.
2. When the transcription finishes (or is manually stopped), the activity creates a new `ArticleEntity` copy with the `transcriptText` field populated.
3. It then calls `databaseService.updateArticle(updatedArticle)` (or uses the DAO directly) which:
   - Performs the Room `UPDATE` query.
   - Triggers `notifyUpdated(article)` – any registered `OnEntityChangeListener<ArticleEntity>` receives the updated entity.
4. UI components observing the article LiveData (e.g., a detail screen) automatically receive the updated transcript via Room's `LiveData` propagation.

*Note*: The current codebase only displays the transcript; persisting it requires a small addition in `AudioPlaybackActivity.updateTranscriptDisplay()` where, after the final callback, the article is updated via `DatabaseService`.

---

## 6. Summary Diagram
A high‑level PlantUML sequence diagram is provided in `media_engine_integration.puml` (see sibling file) illustrating the flow:
- Play button → UI Activity → Data fetch → MediaPlayerEngine → WhisperTranscriptEngine → UI updates → DatabaseService persistence.

---

## 7. References
- `AudioPlaybackActivity.java` – UI interaction and callbacks.
- `MediaPlayerEngine.java` – Player implementation and listener plumbing.
- `WhisperTranscriptEngine.java` – Transcription chain.
- `DatabaseService.java` – CRUD service and observer hooks.
- `ArticleEntity.java` – Room entity with `transcriptText` column.
