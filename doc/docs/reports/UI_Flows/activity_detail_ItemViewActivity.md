# ItemViewActivity

**Intent**: Display detailed article information and provide actions such as opening in embedded/webview, external browser, toggling read status, copying URL, and launching audio/video playback.

**Lifecycle Management**:
- `onCreate`: Sets layout, extracts intent extras (article ID, title, URL, etc.), populates UI fields, sets up action buttons and media button detection.
- No additional lifecycle overrides beyond default; UI updates are driven by user interaction.

**Key Methods**:
- `detectAndWireMediaButtons()`: Uses `UrlContentDetector` to determine media type and shows appropriate playback buttons (`AudioPlaybackActivity` / `VideoPlaybackActivity`).
- `launchAudioPlayback(String)`, `launchVideoPlayback(String)`: Start respective playback activities with extras.
- `setupActionButtons()`: Binds UI buttons for embedded/webview, private webview, external browser, read‑status toggle, and URL copy.
- `toggleReadStatus()`: Updates read flag via injected `DatabaseService` and UI label.
- `copyUrlToClipboard()`: Copies article URL to clipboard.
- `launchEmbeddedWebView()` / `launchPrivateWebView()`: Start `WebViewActivity` or `PrivateWebViewActivity` with article title and URL.

**UI Bindings / ViewBinding**:
- Uses classic `findViewById` for `TextView`s, `Button`s.
- No generated ViewBinding.

**Interaction with ViewModels / Services**:
- Injects `DatabaseService` via Hilt (`@Inject`).
- Directly calls `databaseService.updateReadStatusAsync` to persist read flag.
- No separate Android `ViewModel`; service acts as repository.

**Navigation Flow**:
- From `MainActivity` article click → `ItemViewActivity` (extras passed).
- Media button clicks → `AudioPlaybackActivity` / `VideoPlaybackActivity`.
- WebView button clicks → `WebViewActivity` / `PrivateWebViewActivity`.
- Back navigation handled by default `finish()`.
