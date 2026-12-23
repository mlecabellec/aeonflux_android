# Google Play Technical Requirements & Quality Constraints

This document summarizes the technical mandates, security policies, and core app quality criteria enforced by Google Play for new Android applications in 2026.

---

## 1. Platform & SDK Requirements

### Target API Level
* **Requirement:** New apps and app updates must target **Android 16 (API level 36)** or higher (`compileSdk 36`, `targetSdk 36`).
* **Implication:** Must upgrade Android Gradle Plugin (AGP) to a version supporting API 36 (AGP `8.7+` / `8.9+`) and adopt Android 15/16 behavioral changes.

### 16 KB Memory Page Size Compatibility (Native Code)
* **Requirement:** Every app containing native shared libraries (`.so`) must support **16 KB memory page sizes** on 64-bit devices (`arm64-v8a`, `x86_64`).
* **Two levels of alignment are required:**
  1. **ELF Segment Alignment:** All compiled `.so` files — including the C++ STL (`libc++_shared.so`) — must have `LOAD` segments aligned to `16384` bytes (`2**14`). Requires **NDK r27+** (or **NDK r28+**, which enables 16 KB alignment by default) and `-Wl,-z,max-page-size=16384`.
  2. **ZIP / APK Alignment:** Uncompressed `.so` libraries inside the `.aab`/`.apk` must be 16 KB zip-aligned. Requires **AGP 8.5.1+**.
* **Verification:** Inspect `.so` headers with `llvm-objdump -p` / `readelf -l` (`Align 0x4000`) and test on a 16 KB Android emulator image.

### 64-Bit Architecture Support
* All apps with native code must include 64-bit ABIs (`arm64-v8a`, and `x86_64` if supporting `x86`).
* Native compiler flags must match baseline ISA features for each ABI (e.g., baseline `armv8-a` for `arm64-v8a`) unless guarded by runtime CPU feature detection, to avoid `SIGILL` crashes on older hardware.

### App Bundle Format & Size Limits
* **Format:** Must upload an **Android App Bundle (`.aab`)**; APKs are no longer accepted for new apps.
* **Base Module Download Limit:** Maximum **200 MB** compressed download size per base/feature module. Large binary assets (such as ML model weights) should be monitored or moved to **Play Asset Delivery** / on-demand download.

---

## 2. Build Hardening, Signing & Packaging

* **App Signing:** Release builds must be signed with an upload key (enrolled in Google Play App Signing). Debug-signed bundles are rejected.
* **Code Shrinking & Obfuscation:** Enable R8 (`minifyEnabled true`, `shrinkResources true`) with explicit `proguard-rules.pro` keep rules for JNI bridges, Room entities/DAOs, Hilt components, and reflection-based serialization (Gson/Retrofit).
* **Upload Mapping & Native Debug Symbols:** Upload `mapping.txt` and native debug symbols (`ndk.debugSymbolLevel = 'SYMBOL_TABLE'` or `'FULL'`) so Play Console Android Vitals can symbolicate Java and C++ crashes.
* **App Launcher Icon:** Must define `android:icon` (and `android:roundIcon`) using an **Adaptive Icon** (`mipmap-anydpi-v26`) with foreground, background, and monochrome layers (for Android 13+ themed icons).

---

## 3. Permissions & Foreground Services (FGS)

* **Principle of Least Privilege:** Declare only permissions actively used by core user-facing features. Unused permissions trigger policy warnings or rejection.
* **Runtime Permissions:** Android 13+ requires runtime requesting of `POST_NOTIFICATIONS` before posting user-visible notifications.
* **Foreground Services (Android 14+):**
  * Every foreground service must declare an explicit `android:foregroundServiceType` (e.g., `mediaPlayback`) and matching permission (`FOREGROUND_SERVICE_MEDIA_PLAYBACK`).
  * Services declared in the manifest must actually be invoked by a clear user-facing flow and documented via Play Console's FGS declaration (including a demo video).
* **Component Export Security:** Only `MainActivity` (launcher) or components intentionally handling external intents should have `android:exported="true"`. Internal activities and services must set `android:exported="false"`.

---

## 4. Network, Cryptography & WebView Security

* **HTTPS by Default:** `cleartextTrafficPermitted="false"` in `network_security_config.xml`.
* **Certificate Trust:** Production `<base-config>` must trust only `<certificates src="system" />`. Trusting `<certificates src="user" />` should be restricted to `<debug-overrides>`.
* **Cryptographic Storage:** Secrets encrypted with `AndroidKeyStore` must initialize `KeyGenerator` with `KeyGenParameterSpec` (AES-256-GCM) so keys persist securely in hardware-backed storage across restarts.
* **WebView Hardening:**
  * Validate URL schemes (`http://` / `https://`) before calling `loadUrl()`.
  * Disable `setAllowFileAccess(false)` and `setAllowContentAccess(false)` when loading remote web pages.
  * Prefer `WebViewAssetLoader` over `file:///android_asset/` for local HTML assets.
  * Never expose `@JavascriptInterface` bridges to untrusted remote content.

---

## 5. UI, Android 15/16 UX & Core App Quality (Android Vitals)

* **Edge-to-Edge Display (Android 15/16):** Targeting API 35+ enforces edge-to-edge rendering. Apps must apply `WindowInsets` padding so toolbars, drawers, and bottom controls do not overlap system status or navigation bars. Avoid deprecated `android:statusBarColor`.
* **Predictive Back Navigation:** Migrate deprecated `Activity.onBackPressed()` overrides to `OnBackPressedDispatcher` (`OnBackPressedCallback`).
* **Minimum Functionality:** Every reachable screen and menu item must be complete and functional (no placeholder screens, dead buttons, or broken flows).
* **Data Persistence Safety:** Avoid `.fallbackToDestructiveMigration()` in production Room databases; define explicit `Migration` objects and export schemas (`exportSchema = true`).
* **Android Vitals Bad-Behavior Thresholds:**
  * User-perceived crash rate: must stay below **1.09%** overall (and **< 8%** per device model).
  * User-perceived ANR rate: must stay below **0.47%** overall.
  * Avoid excessive wake locks, background battery drain, and main-thread disk/network I/O.
