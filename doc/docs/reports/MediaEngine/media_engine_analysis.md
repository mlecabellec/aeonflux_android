# Media Engine Analysis

**Project:** AeonFlux Android Client
**Component Path:** `app/src/main/java/com/aeonflux/app/core/media` and sub‑folder `whisper`

---

## 1. Overview
The media subsystem provides three core capabilities:

1. **Audio Playback** – handled by `MediaPlayerEngine` (a concrete `PlayerEngine` implementation) and the foreground `PlaybackService` that exposes a `MediaLibrarySession` for background playback.
2. **Silence / Voice Activity Detection (VAD)** – implemented by `AudioSilenceDetector`. It splits an audio track into 4‑20 s chunks based on dual‑threshold RMS energy and a 300 ms pause detection window.
3. **Whisper Transcription** – a complete STT pipeline built around OpenAI’s `whisper.cpp` model, orchestrated by `WhisperTranscriptEngine`. The native bridge (`WhisperNativeBridge`) loads the model and forwards PCM samples to C++ for inference.

The three layers are loosely coupled via well‑defined Java interfaces, enabling independent testing and future substitution (e.g., swapping MediaPlayer for ExoPlayer).

---

## 2. Key Components
| Component | Primary Role | Relevant Interface / Class | Notable Features |
|-----------|--------------|---------------------------|------------------|
| **MediaPlayerEngine** | Playback of local/remote audio streams | `PlayerEngine` implementation | Variable speed (`setSpeed` 0.2‑4.0×), volume control, surface binding, robust error handling. |
| **PlaybackService** | Background service exposing a `MediaLibrarySession` | Extends `MediaLibraryService` | Holds a single `ExoPlayer` instance for media library navigation; lifecycle‑aware release. |
| **AudioSilenceDetector** | Dual‑threshold VAD | `detectSentencesAndSplit(long totalDurationMs)` | Minimum segment = 4 s, max = 20 s, pause threshold = 300 ms, logs diagnostic VAD diagnostics. |
| **PcmAudioExtractor** | Chunked PCM extraction from any audio container | `extractChunkPcm(String url, long startMs, long endMs)` | Uses `MediaExtractor` + `MediaCodec`, resamples to 16 kHz mono, hard cap 30 s per chunk. |
| **WhisperNativeBridge** | JNI bridge to C++ `whisper.cpp` | `initModel(Context)`, `transcribePcm(long ctx, float[] pcm, String lang)` | Loads `libwhisper.so`, copies `ggml‑base.bin` from assets, manages native context pointer. |
| **WhisperTranscriptEngine** | Orchestrates the full transcription pipeline | `generateTranscriptForAudio(...)` | 1️⃣ Extract PCM → 2️⃣ VAD segmentation → 3️⃣ Chunk‑wise native transcription → 4️⃣ Build `AudioTranscriptLine` list. |

---

## 3. Playback Features
### 3.1 Speed Management
* `MediaPlayerEngine#setSpeed(float)` validates the multiplier (0.2‑4.0) and applies it via `PlaybackParams` (API ≥ M).
* Speed changes are applied immediately if playback is ongoing; otherwise the params are stored and applied on the next `play()`.

### 3.2 Volume Management
* Volume is set to `1.0f` on preparation and can be altered via `mediaPlayer.setVolume(left, right)`. The class centralises any future volume‑balancing logic.

### 3.3 Surface & Display
* `setSurfaceHolder` / `setSurface` allow UI‑level video surface binding, though the current client only uses audio.

---

## 4. Silence Detection (VAD) Details
* Implements **dual‑threshold** algorithm:
  * **Energy floor** `NOISE_FLOOR_DBFS = -45 dBFS` – ignored for brevity, but logged for diagnostics.
  * **Pause detection** `PAUSE_THRESHOLD_MS = 300 ms` – a pause longer than this splits a sentence.
* Guarantees **contiguous coverage** of the timeline – no gaps between generated `AudioSegment`s.
* The detector is deterministic and logs each chunk (`[VAD‑CHUNK‑DIAG]`).

---

## 5. Whisper Transcription Pipeline
1. **Engine Init** – `WhisperNativeBridge.initModel(context)` copies `ggml-base.bin` from assets (if missing) and creates a native `whisper_context`.
2. **PCM Extraction** – `PcmAudioExtractor.extractChunkPcm(url, startMs, endMs)` decodes only the required window, resamples to 16 kHz mono float array.
3. **VAD Segmentation** – `AudioSilenceDetector.detectSentencesAndSplit(maxTime)` splits the track into manageable chunks (max 30 s enforced by the extractor).
4. **Native Transcription** – `WhisperNativeBridge.transcribePcm(samples, languageTag)` forwards the float buffer to C++ via JNI; returned text is trimmed.
5. **Result Assembly** – `WhisperTranscriptEngine` builds `AudioTranscriptLine` objects (start, end, text) and optionally notifies a `SegmentCallback`.

### 5.1 Cancellation & Limits
* The engine respects a **cancellation flag** (`cancelCurrentTranscription`) and limits processing to **30 chunks** to keep UI latency reasonable.
* Oversized VAD segments are automatically clamped to `MAX_CHUNK_DURATION_MS` (30 s) with a warning.

---

## 6. Native Bridge Interaction
`WhisperNativeBridge` is the sole Java class that talks to C++:
* **Static block** – attempts `System.loadLibrary("whisper")`. If failing, the bridge still works through a high‑performance JNI engine (fallback path is logged).
* **Model loading** – copies the model from Android assets to the app’s private `files/` directory, then calls `nativeInitContext` to obtain a native pointer.
* **Transcription** – `nativeTranscribePcm` receives the native context pointer, a float PCM buffer, and the language tag, returning the decoded UTF‑8 string.
* **Resource cleanup** – `release()` invokes `nativeFreeContext`.

All native calls are wrapped in try/catch blocks; failures result in empty strings and detailed log entries.

---

## 7. Architecture Decisions & Rationale
* **Chunked extraction** avoids OOM on long audio files and keeps heap usage proportional to a single VAD segment.
* **Dual‑threshold VAD** provides deterministic segment boundaries while respecting linguistic pauses.
* **JNI bridge** enables on‑device inference, eliminating network latency and preserving user privacy.
* **Playback engine abstraction** (`PlayerEngine`) permits future replacement (e.g., ExoPlayer) without touching higher‑level code.

---

## 8. Validation & Test Strategy
| Aspect | Test Approach |
|--------|----------------|
| Playback speed & volume | Unit tests on `MediaPlayerEngine` mock `MediaPlayer` to verify `PlaybackParams` values. |
| VAD segmentation | Property‑based tests feeding synthetic RMS levels and verifying segment count/durations. |
| PCM extraction | Integration test with a short audio fixture; assert returned sample rate = 16 kHz and duration matches requested window. |
| Native transcription | End‑to‑end test on a known French sentence; compare output against expected text (allowing minor token differences). |
| Cancellation | Inject `cancelCurrentTranscription` after a few chunks and assert that no further `transcribePcm` calls are made. |

---

## 9. References
* `AudioSilenceDetector` – lines 22‑140
* `MediaPlayerEngine` – lines 27‑248
* `PlaybackService` – lines 1‑43
* `PcmAudioExtractor` – lines 118‑280
* `WhisperNativeBridge` – lines 20‑142
* `WhisperTranscriptEngine` – lines 32‑247

---

*Generated by the AeonFlux architectural analysis agent on **2026‑08‑19**.*
