# AudioPlaybackActivity

**Intent**: Provide audio stream playback with timeline seeking, jump controls, speed selection, and on‑device speech‑to‑text (OpenAI Whisper) transcription.

**Lifecycle Management**:
- `onCreate`: Sets layout, initializes playback controls, karaoke transcript view, extracts intent extras (`EXTRA_AUDIO_URL`, `EXTRA_AUDIO_TITLE`), requests notification permission, and starts the audio stream.
- `onNewIntent`: Handles subsequent intents to replace the current stream without recreating the activity.
- No explicit `onStart`/`onResume` overrides; playback state is managed by `PlayerEngine` callbacks.

**Key Methods**:
- `handleAudioIntent(Intent)`: Retrieves URL/title extras, updates UI, and calls `startActiveAudioStream`.
- `startActiveAudioStream(String, String)`: Prepares a `MediaPlayerEngine`, sets listener for preparation, completion, errors, and begins playback.
- `setupPlaybackControls()`: Binds SeekBar, play/pause button, jump buttons (‑30 s, ‑5 s, +5 s, +30 s), and speed selector buttons.
- `setupKaraokeTranscriptView()`: Initializes Whisper engine, transcript RecyclerView, and toggle button.
- `updateTranscriptDisplay(...)`: Runs Whisper transcription in a background executor and updates UI.
- `togglePlayPause()`, `seekRelative(long)`, `setPlaybackSpeed(float)`: Control playback.
- `updateProgressUi()`: Refreshes timeline UI and synchronises transcript position.

**UI Bindings / ViewBinding**:
- Uses classic `findViewById` for all widgets (`SeekBar`, `TextView`s, `Button`s, `RecyclerView`).
- No generated ViewBinding class.

**Interaction with ViewModels / Services**:
- Directly uses `PlayerEngine` and `WhisperTranscriptEngine`; no Android `ViewModel`.
- Notification helper `MediaNotificationHelper` is invoked for media controls.

**Navigation Flow**:
- Launched from `ItemViewActivity` via `launchAudioPlayback` with article URL and title.
- Returns to `ItemViewActivity` on back press (standard Android back stack).
