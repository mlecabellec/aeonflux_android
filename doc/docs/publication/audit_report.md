# AeonFlux Codebase Audit Report (Google Play Readiness)

**Audit Date:** 2026-12-23  
**Reviewed Commit:** `b7cca50` (`master`)  
**Application ID:** `com.aeonflux.app` (`versionCode = 1`, `versionName = "1.0.0"`)

---

## 1. Critical Blockers (Will Cause Rejection or Upload Failure)

| ID | Finding | Location | Required Action |
| :--- | :--- | :--- | :--- |
| **BLK-01** | **Outdated `compileSdk` / `targetSdk` (`34`)** — Google Play requires `targetSdk 36` (Android 16) for new apps. | `app/build.gradle` (L44, L50) | Upgrade AGP (`8.7+`/`8.9+`), `compileSdk 36`, and `targetSdk 36`. |
| **BLK-02** | **Incomplete 16 KB Page Size Alignment** — `CMakeLists.txt` passes `-Wl,-z,max-page-size=16384`, but AGP `8.3.1` does not 16 KB zip-align uncompressed `.so` files, and NDK `26.1.10909125`'s `libc++_shared.so` is not 16 KB ELF-aligned. | `gradle/libs.versions.toml` (L2), `app/build.gradle` (L45, L58), `app/src/main/cpp/CMakeLists.txt` (L10) | Upgrade AGP to `8.7+` and NDK to `r28+` (or `r27c+`), then verify all `.so` files in the `.aab` are 16 KB aligned. |
| **BLK-03** | **Missing App Launcher Icon** — `<application>` defines neither `android:icon` nor `android:roundIcon`, and no `mipmap-*` icon resources exist in `app/src/main/res/`. | `app/src/main/AndroidManifest.xml` (L10–L19) | Create Adaptive Icon (`mipmap-anydpi-v26/ic_launcher.xml`, foreground/background/monochrome layers, legacy PNGs) and declare `android:icon` & `android:roundIcon`. |
| **BLK-04** | **Incomplete Release Build Config** — `minifyEnabled false`, no `shrinkResources`, missing `app/proguard-rules.pro` file, and no release `signingConfigs`. | `app/build.gradle` (L75–L80) | Create `app/proguard-rules.pro` (keep JNI, Room, Gson, Hilt), enable R8 shrinking, add `ndk.debugSymbolLevel`, and configure upload keystore signing via env/local properties. |
| **BLK-05** | **Unused Foreground Service & Permissions** — `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, and `PlaybackService` are declared in the manifest, but `PlaybackService` is never started or bound anywhere in Java code. | `app/src/main/AndroidManifest.xml` (L6–L7, L83–L91), `PlaybackService.java` | Either integrate `PlaybackService` into audio/video playback (and prepare Play Console FGS demo video) **or** remove `PlaybackService` and both FGS permissions for v1.0. |
| **BLK-06** | **Placeholder `SettingsActivity`** — Renders only 3 static `TextView`s with no interactive controls and no toolbar/back navigation (risks Google Play "Minimum Functionality" rejection). | `SettingsActivity.java`, `activity_settings.xml` | Implement working settings (e.g., refresh interval, clear cache, Privacy Policy link, About link) with an ActionBar/Toolbar, or hide the menu entry until implemented. |

---

## 2. High-Risk Issues (Security, Device Crashes, Policy Warnings)

| ID | Finding | Location | Required Action |
| :--- | :--- | :--- | :--- |
| **SEC-01** | **Broken Android KeyStore Initialization** — `CryptographyManager` calls `keyGenerator.init(256)` on `"AndroidKeyStore"`, which throws `InvalidAlgorithmParameterException` on Android and silently falls back to an ephemeral in-memory key lost on every restart. | `CryptographyManager.java` (L38–L55) | Initialize `KeyGenerator` with `KeyGenParameterSpec.Builder(MASTER_KEY_ALIAS, PURPOSE_ENCRYPT \| PURPOSE_DECRYPT)` using GCM + `NoPadding` + 256-bit key size. |
| **STB-01** | **Potential `SIGILL` Crashes on Older Devices** — `CMakeLists.txt` forces `-march=armv8-a+fp16+dotprod` on `arm64-v8a` and `-mavx -mfma` on `x86_64`, which will crash ARMv8.0 devices (e.g., Cortex-A53/A57/A72) with `SIGILL`. | `app/src/main/cpp/CMakeLists.txt` (L18–L24) | Use baseline `-march=armv8-a` (or runtime CPU feature detection) to ensure universal ABI compatibility. |
| **SEC-02** | **Over-Exported Activity** — `AudioPlaybackActivity` has `android:exported="true"` with no `<intent-filter>` or permission guard, allowing external apps to launch it with arbitrary `EXTRA_AUDIO_URL` intents. | `app/src/main/AndroidManifest.xml` (L68–L71) | Change to `android:exported="false"`. |
| **SEC-03** | **User CA Certificates Trusted in Release** — `<base-config>` trusts `<certificates src="user" />`, permitting MITM certificates in production builds. | `app/src/main/res/xml/network_security_config.xml` (L4–L7) | Keep only `<certificates src="system" />` in `<base-config>` and move `<certificates src="user" />` into `<debug-overrides>`. |
| **POL-01** | **Inaccurate Third-Party Attributions in `about.html`** — References legacy *"Vosk"*, **DeepLearning4j / ND4J**, and **ZeroMQ / JZMQ ("Industrial Data-over-Sound")** from another project, while omitting Media3/ExoPlayer, OkHttp, Retrofit, and Gson. | `app/src/main/assets/about.html` (L123–L169) | Replace with accurate AeonFlux overview, real dependency licenses, and a link to the Privacy Policy. |
| **PKG-01** | **77.7 MB Model Binary in `assets/` (Git-Ignored)** — `ggml-base.bin` is ignored by `.gitignore` (breaks clean CI builds) and adds ~78 MB to initial app download size. | `app/src/main/assets/ggml-base.bin`, `.gitignore` (L28) | Verify total `.aab` size stays well under 200 MB, ensure reproducible provisioning for release builds, and consider Play Asset Delivery / on-demand download. |
| **SEC-04** | **WebView Hardening Gaps** — `WebViewActivity` enables JavaScript without validating `http://`/`https://` URL schemes or explicitly setting `setAllowFileAccess(false)` / `setAllowContentAccess(false)`. `AboutActivity` uses `file:///android_asset/` with `setAllowFileAccess(true)`. | `WebViewActivity.java` (L83–L106), `AboutActivity.java` (L54–L74) | Enforce `http`/`https` scheme validation and disable file/content access in `WebViewActivity`; consider `WebViewAssetLoader` in `AboutActivity`. |

---

## 3. Quality, Android 15/16 UX & Maintainability Warnings

* **Edge-to-Edge Layout Compatibility (Android 15/16):** `themes.xml` sets deprecated `android:statusBarColor`. When targeting API 35/36, system bars draw transparently over app layouts; apply `WindowInsets` padding across all activities to prevent UI overlap.
* **Deprecated `onBackPressed()`:** `WebViewActivity.java` (L156) and `PrivateWebViewActivity.java` (L244) override `onBackPressed()` instead of using `OnBackPressedDispatcher` (breaks Android 14+ predictive back).
* **Destructive Room Migration:** `DatabaseModule.java` (L41) calls `.fallbackToDestructiveMigration()` and `AppDatabase.java` sets `exportSchema = false`. Remove destructive fallback before production so schema updates never wipe user subscriptions/articles.
* **Hardcoded UI Strings & Jetifier:** Extract hardcoded strings from layouts/activities into `res/values/strings.xml`, and remove `android.enableJetifier=true` from `gradle.properties` once verified unnecessary.
* **Store Listing Accuracy:** Do not copy unimplemented roadmap features from `README.md` (Bluesky, Google Cloud TTS, Gemini summarization) into the Play Store listing.

---

## 4. Compliant Practices Already in Place

* `cleartextTrafficPermitted="false"` enforced in `network_security_config.xml`.
* 64-bit native ABIs (`arm64-v8a`, `x86_64`) included in `app/build.gradle`.
* `POST_NOTIFICATIONS` runtime permission check gated on API 33+ in `MediaNotificationHelper.java`, with `PendingIntent.FLAG_IMMUTABLE`.
* `RECEIVER_NOT_EXPORTED` applied when registering dynamic broadcast receivers in `AudioPlaybackActivity` and `VideoPlaybackActivity`.
* `backup_rules.xml` and `data_extraction_rules.xml` configured to exclude sensitive preference files.
* Zero advertising SDKs, zero analytics/tracking SDKs, minimal permission footprint.

---

## 5. Prioritized Remediation Roadmap

1. **Phase 1 — Toolchain & Build Compliance:** Upgrade AGP (`8.7+`), NDK (`r28+`), `compileSdk 36`, `targetSdk 36`; fix `CMakeLists.txt` ISA flags; verify 16 KB `.so` alignment; add `proguard-rules.pro`, R8 shrinking, native debug symbols, and release signing config.
2. **Phase 2 — Security & Stability Fixes:** Fix `CryptographyManager` `KeyGenParameterSpec`; set `AudioPlaybackActivity` `exported="false"`; restrict user CAs to debug; harden `WebViewActivity`; remove `.fallbackToDestructiveMigration()`.
3. **Phase 3 — Manifest, UI & Store Readiness:** Resolve `PlaybackService` / FGS permissions; add Adaptive Launcher Icon; complete or hide `SettingsActivity`; update `about.html`; handle edge-to-edge `WindowInsets` and `OnBackPressedDispatcher`.
4. **Phase 4 — Administrative & Play Console Submission:** Publish Privacy Policy URL, create store graphics/screenshots, upload signed `.aab` to Internal Testing, review Pre-launch Report, complete 12-tester / 14-day Closed Test, and submit to Production.
