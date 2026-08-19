# VideoPlaybackActivity

**Intent**: Render video streams with timeline controls, seeking, speed selection, and surface rendering.

**Lifecycle Management**:
- `onCreate`: Sets content view, extracts `EXTRA_VIDEO_URL`/`EXTRA_VIDEO_TITLE`, configures `SurfaceView`, playback controls, and registers a broadcast receiver for stop actions.
- `onStart`/`onStop`: Register/unregister the stop‑media broadcast receiver to handle notification‑driven stop.
- No additional overrides; playback state is managed via `PlayerEngine` callbacks.

**Key Methods**:
- `handleVideoIntent(Intent)`: Retrieves URL/title, updates UI labels.
- `setupPlaybackControls()`: Binds `SeekBar`, play/pause button, jump buttons (‑30 s, ‑5 s, +5 s, +30 s) and speed selector chips (80‑150%).
- `togglePlayPause()`, `seekRelative(long)`, `setPlaybackSpeed(float)`: Control video playback.
- `updateProgressUi()`: Sync UI timeline and duration.
- `onPrepared` listener: Starts playback, shows media notification.
- `onCompletion` listener: Updates UI when video ends.

**UI Bindings / ViewBinding**:
- Classic `findViewById` for `SurfaceView`, `SeekBar`, `TextView`s, `Button`s.
- No generated ViewBinding class.

**Interaction with ViewModels / Services**:
- Directly uses `PlayerEngine` (MediaPlayerEngine) and `MediaNotificationHelper`; no Android `ViewModel`.

**Navigation Flow**:
- Launched from `ItemViewActivity` via `launchVideoPlayback` with article URL and title.
- Returns to caller on back press (standard activity stack).
