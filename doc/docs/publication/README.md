# Google Play Publication Guide & Release Readiness

This section documents all **administrative**, **policy**, and **technical** requirements, constraints, and audit findings required to prepare **AeonFlux** (`com.aeonflux.app`) for its first publication on the Google Play Store.

---

## Documentation Pages

* [Administrative & Play Console Guide](administrative_guide.md) — Step-by-step Google Play Console workflow, account & testing rules, ready-to-use Store Listing field values, graphic asset specifications, and policy/App Content declarations.
* [Technical Requirements & Quality Constraints](technical_requirements.md) — Google Play technical mandates (Target API 36, 16 KB memory page sizes, AAB packaging, R8/ProGuard, signing, permissions, WebView hardening, Foreground Services, edge-to-edge, Android Vitals).
* [Codebase Compliance Audit Report](audit_report.md) — Line-by-line review of the current AeonFlux codebase against Google Play requirements, grouped by severity, with a prioritized remediation roadmap.
* [Privacy Policy](privacy_policy.md) — Ready-to-host Privacy Policy aligned with AeonFlux's free & open-source, zero-tracking, zero-health-data, zero-ads architecture (mirrored at repo root `PRIVACY_POLICY.md`).
* [Google Play Console Declarations](play_console_declarations.md) — Complete Play Console declaration matrix, Data Safety CSV import (`data_safety_declaration.csv`), and machine-readable record (`declarations.json`).
* [CS-0040 Google Play Compliance Ruleset](../architecture/CS-0040.md) — Permanent project constraints enforced via `helpers/verify_play_compliance.sh`, `helpers/manage_keystore.sh`, and GitHub/Gitea CI workflows.

### Temporary Store Graphic Assets (`news`, `feeds`, `flow`)
Located in `doc/docs/publication/assets/` (ready for Play Console upload; replace temporary screenshots with real device captures when available):
* `play_store_icon_512x512.png` (`512×512`, 32-bit RGBA PNG)
* `feature_graphic_1024x500.png` (`1024×500`, 24-bit RGB PNG, no alpha)
* `screenshot_01_news_stream_1080x1920.png` through `screenshot_04_podcast_whisper_1080x1920.png` (`1080×1920`, 24-bit RGB PNG)

---

## Master Release Readiness Checklist

### Administrative & Store Presence
- [ ] Google Play Developer account created ($25 fee) and identity verified.
- [ ] Public HTTPS **Privacy Policy** hosted and linked.
- [ ] Store listing text finalized (App Name, Short Description, Full Description).
- [ ] Graphic assets created: `512×512` App Icon, `1024×500` Feature Graphic, 2–8 Phone Screenshots.
- [ ] App Content declarations completed (App Access, Ads, IARC Content Rating, Target Audience, Data Safety, News/Gov/Financial, FGS if applicable).
- [ ] Play App Signing enrolled and upload keystore backed up safely outside Git.
- [ ] Closed Testing completed (**12+ opted-in testers for 14 consecutive days**, required for personal developer accounts created after Nov 13, 2023).

### Technical & Codebase Readiness
- [ ] Upgrade AGP (`8.7+`), NDK (`r28+`), `compileSdk 36`, and `targetSdk 36`.
- [ ] Verify **16 KB memory page size** ELF & zip alignment on all native `.so` libraries (`libwhisper.so`, `libc++_shared.so`).
- [ ] Add adaptive launcher icon (`android:icon` and `android:roundIcon`).
- [ ] Create `app/proguard-rules.pro`, enable `minifyEnabled true` and `shrinkResources true`, and configure release signing.
- [ ] Resolve unused `PlaybackService` / `FOREGROUND_SERVICE_MEDIA_PLAYBACK` (either wire it with demo video or remove it for v1.0).
- [ ] Fix `CryptographyManager` Android KeyStore `KeyGenParameterSpec` initialization.
- [ ] Remove non-baseline CPU instruction flags (`+fp16+dotprod`, `-mavx -mfma`) in `CMakeLists.txt` to prevent `SIGILL` crashes.
- [ ] Set `AudioPlaybackActivity` `android:exported="false"` and restrict `<certificates src="user" />` to debug builds.
- [ ] Harden `WebViewActivity` URL scheme validation and file/content access settings.
- [ ] Complete or remove placeholder `SettingsActivity`, and update `about.html` attributions.
- [ ] Verify edge-to-edge layout insets (Android 15/16) and migrate deprecated `onBackPressed()` to `OnBackPressedDispatcher`.
- [ ] Build signed `.aab` (`./gradlew bundleRelease`) and validate via Play Console Internal Testing Pre-launch Report.
