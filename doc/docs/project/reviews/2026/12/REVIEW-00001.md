# Review REVIEW-00001: Google Play First Publication Compliance Review

- **[REVIEW-001.1] Review Reference:** `REVIEW-00001` (Date: 2026-12-23)
- **[REVIEW-001.2] Title, Description & Purpose:** Pre-publication audit and remediation review of the AeonFlux Android application (`com.aeonflux.app`) against Google Play Developer Program Policies, technical mandates (API 36, 16 KB page alignment, R8, signing), security standards, and project coding rules (`CS-0010`–`CS-0040`).
- **[REVIEW-001.3] List of Reviewed Code:**
  - `app/build.gradle`, `gradle/libs.versions.toml`, `gradle/wrapper/gradle-wrapper.properties`, `gradle.properties`
  - `app/src/main/AndroidManifest.xml`, `app/src/main/res/xml/network_security_config.xml`, `app/src/main/res/values/themes.xml`, `app/src/main/res/values/strings.xml`
  - `app/src/main/cpp/CMakeLists.txt`, `app/src/main/cpp/whisper-jni.cpp`
  - `app/src/main/java/com/aeonflux/app/MainActivity.java`
  - `app/src/main/java/com/aeonflux/app/core/security/CryptographyManager.java`
  - `app/src/main/java/com/aeonflux/app/core/database/AppDatabase.java`, `DatabaseModule.java`, `DatabaseService.java`
  - `app/src/main/java/com/aeonflux/app/ui/WebViewActivity.java`, `PrivateWebViewActivity.java`, `AboutActivity.java`, `SettingsActivity.java`
  - `app/src/main/assets/about.html`
  - `helpers/activate_env.sh`, `helpers/android_kit_setup.py`, `helpers/android_kit_setup.sh`, `.github/workflows/build.yml`
- **[REVIEW-001.4] List of Reviewed Features & Constraints:**
  - `CS-0010` (Quality & Traceability), `CS-0020` (AI Agent Rules), `CS-0030` (Java Standards), `CS-0040` (Google Play Compliance Standards).
- **[REVIEW-001.5] List of Issues Found During Review:**
  1. `BLK-01`: `compileSdk`/`targetSdk` stuck at `34` (API 36 required).
  2. `BLK-02`: AGP `8.3.1` + NDK `26.1.10909125` cannot produce 16 KB aligned `libc++_shared.so` or 16 KB ZIP-aligned `.so` entries.
  3. `BLK-03`: Missing `android:icon` / `android:roundIcon` and `mipmap-*` resources.
  4. `BLK-04`: `minifyEnabled false`, missing `app/proguard-rules.pro`, missing release signing configuration and native debug symbols.
  5. `BLK-05`: Unused `FOREGROUND_SERVICE` / `FOREGROUND_SERVICE_MEDIA_PLAYBACK` permissions and unregistered-in-code `PlaybackService` declaration.
  6. `BLK-06`: Placeholder static `SettingsActivity` without interactive controls or toolbar.
  7. `SEC-01`: `CryptographyManager` called `keyGenerator.init(256)` on `AndroidKeyStore`, failing silently into an ephemeral in-memory key.
  8. `STB-01`: `CMakeLists.txt` forced `+fp16+dotprod` (ARMv8.2+) and `-mavx -mfma`, risking `SIGILL` crashes on older hardware.
  9. `STB-02`: `MainActivity.onSwiped()` removed from an empty `sampleArticles` list (`IndexOutOfBoundsException` crash on swipe).
  10. `SEC-02`: `AudioPlaybackActivity` declared `android:exported="true"` with no intent-filter.
  11. `SEC-03`: `network_security_config.xml` trusted `<certificates src="user" />` in `<base-config>` (release builds).
  12. `SEC-04`: `WebViewActivity` lacked `http`/`https` scheme validation and explicit `setAllowFileAccess(false)` / `setAllowContentAccess(false)`.
  13. `POL-01`: `about.html` referenced legacy Vosk, DeepLearning4j, and ZeroMQ while omitting Media3, OkHttp, Retrofit, and Gson.
  14. `UX-01`: Deprecated `android:statusBarColor`, missing Android 15/16 edge-to-edge `WindowInsets`, and deprecated `onBackPressed()` overrides.
  15. `DB-01`: Room `exportSchema = false` and `.fallbackToDestructiveMigration()` in production DI module.
  16. `ENV-01`: Discrepancy between `gradle-wrapper.properties` (`9.3.0`), `.github/workflows/build.yml` (`8.9`), and `helpers/activate_env.sh` (hardcoded `/home/vortigern` path).
- **[REVIEW-001.6] List of Issues Resolved During Review:**
  - All 16 issues above (`BLK-01`–`BLK-06`, `SEC-01`–`SEC-04`, `STB-01`–`STB-02`, `POL-01`, `UX-01`, `DB-01`, `ENV-01`) resolved under `TSK-20261223-001`, automated via `helpers/verify_play_compliance.sh`, GitHub Actions, and Gitea Actions.
- **[REVIEW-001.7] List of Issues Not Resolved During Review (Owner / External Actions):**
  - Google Play Console registration, upload keystore generation, public HTTPS Privacy Policy hosting, graphic asset upload/screenshots, App Content form submission, and 12-tester / 14-day closed test (tracked explicitly in `TSK-20261223-001.15`–`TSK-20261223-001.24`).
- **[REVIEW-001.8] List of Issues to Be Reviewed in the Future:**
  - Moving `ggml-base.bin` (77.7 MB, currently git-ignored in `assets/`) to Play Asset Delivery or SHA-256 verified on-demand download (`TSK-20261223-001.25`).
  - Migrating `AboutActivity` from `file:///android_asset/` to `WebViewAssetLoader`.
  - Wiring `PlaybackService` for background podcast playback in v1.1 (with Play Console FGS demo video).
  - Full extraction of remaining hardcoded UI strings across legacy layouts (`activity_main.xml`, `AddSourceActivity`, etc.) into `strings.xml`.
