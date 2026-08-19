# Build System & Configuration Analysis

## 1. Dependency Inventory

| # | Library (Gradle alias) | Maven Coordinate | Version |
|---|------------------------|------------------|---------|
| 1 | androidx-core-ktx | `androidx.core:core-ktx` | 1.12.0 |
| 2 | androidx-appcompat | `androidx.appcompat:appcompat` | 1.6.1 |
| 3 | material | `com.google.android.material:material` | 1.11.0 |
| 4 | androidx-constraintlayout | `androidx.constraintlayout:constraintlayout` | 2.1.4 |
| 5 | androidx-recyclerview | `androidx.recyclerview:recyclerview` | 1.3.2 |
| 6 | androidx-swiperefreshlayout | `androidx.swiperefreshlayout:swiperefreshlayout` | 1.1.0 |
| 7 | androidx-lifecycle-viewmodel | `androidx.lifecycle:lifecycle-viewmodel` | 2.7.0 |
| 8 | androidx-lifecycle-livedata | `androidx.lifecycle:lifecycle-livedata` | 2.7.0 |
| 9 | room-runtime | `androidx.room:room-runtime` | 2.6.1 |
|10 | room-compiler (annotationProcessor) | `androidx.room:room-compiler` | 2.6.1 |
|11 | hilt-android | `com.google.dagger:hilt-android` | 2.51.1 |
|12 | hilt-compiler (annotationProcessor) | `com.google.dagger:hilt-compiler` | 2.51.1 |
|13 | androidx-work-runtime | `androidx.work:work-runtime` | 2.9.0 |
|14 | androidx-media3-exoplayer | `androidx.media3:media3-exoplayer` | 1.3.1 |
|15 | androidx-media3-session | `androidx.media3:media3-session` | 1.3.1 |
|16 | androidx-media3-ui | `androidx.media3:media3-ui` | 1.3.1 |
|17 | okhttp | `com.squareup.okhttp3:okhttp` | 4.12.0 |
|18 | retrofit | `com.squareup.retrofit2:retrofit` | 2.11.0 |
|19 | retrofit-converter-gson | `com.squareup.retrofit2:converter-gson` | 2.11.0 |
|20 | junit (unit tests) | `junit:junit` | 4.13.2 |
|21 | robolectric (unit tests) | `org.robolectric:robolectric` | 4.11.1 |
|22 | androidx-junit (instrumented) | `androidx.test.ext:junit` | 1.1.5 |
|23 | androidx-espresso-core (instrumented) | `androidx.test.espresso:espresso-core` | 3.5.1 |
|24 | androidx-test-core (instrumented) | `androidx.test:core` | 1.5.0 |

**Major Frameworks**
- **Hilt** (DI)
- **Room** (Persistence)
- **WorkManager** (Background tasks)
- **Media3** (ExoPlayer & Media session)
- **Retrofit + OkHttp** (Networking)
- **AndroidX Lifecycle** (ViewModel & LiveData)

## 2. Build Configuration

| Setting | Value |
|---------|-------|
| **compileSdk** | 34 |
| **minSdk** | 26 |
| **targetSdk** | 34 |
| **NDK version** | 26.1.10909125 |
| **ABI Filters** | arm64-v8a, armeabi‑v7a, x86_64, x86 |
| **Java compatibility** | Java 17 (source & target) |
| **Kotlin** | Not used (no Kotlin plugins declared) |
| **Build Types** |
| • `debug` | default debug, no minification |
| • `release` | `minifyEnabled false`; ProGuard file reference exists but the file is missing, so no code shrinking/obfuscation occurs |
| **Product Flavors** | None defined – single‑variant app |
| **Custom Flags** |
| • C++17 std for native code (`cppFlags "-std=c++17"`)
| • ViewBinding enabled (`viewBinding true`)
| • PMD & Checkstyle enabled for static analysis |

## 3. Manifest Security Profile

### Permissions
| Permission | Protection Level | notes |
|------------|-------------------|------|
| INTERNET | normal | Required for network calls |
| ACCESS_NETWORK_STATE | normal | Allows checking connectivity |
| FOREGROUND_SERVICE | normal | Needed for media playback service |
| FOREGROUND_SERVICE_MEDIA_PLAYBACK | normal | Specific to media playback |
| POST_NOTIFICATIONS | dangerous (API 33+) | Allows posting user‑visible notifications |

*No dangerous storage permissions (READ/WRITE_EXTERNAL_STORAGE) are requested.*

### Component Export Settings
| Component | exported | Intent filter? | Remarks |
|-----------|----------|----------------|---------|
| `MainActivity` | true | yes (MAIN/LAUNCHER) | Correct – entry point |
| `AudioPlaybackActivity` | true | no | Exported without intent filter – likely unnecessary; should be `false` unless accessed from external apps |
| All other activities (`ItemViewActivity`, `SettingsActivity`, `AddSourceActivity`, `ImportOpmlActivity`, `ExportOpmlActivity`, `WebViewActivity`, `PrivateWebViewActivity`, `VideoPlaybackActivity`, `AboutActivity`) | false | no | Properly non‑exported |
| `PlaybackService` | false | yes (media session action) | Correct – service is internal; exported false prevents external binding |

**Finding:** The only questionable export is `AudioPlaybackActivity`. If it is not intended for external invocation, set `android:exported="false"` to tighten the surface.

## 4. ProGuard / R8 Analysis

- The `release` build type sets `minifyEnabled false`. Consequently, R8/D8 code shrinking and obfuscation are **disabled**.
- `proguardFiles` references `proguard-android-optimize.txt` and `proguard-rules.pro`, but **no `proguard-rules.pro` file exists** in the repository (search returned no matches). Therefore, even if minification were enabled, there would be no custom keep rules.
- **Recommendation:** Enable `minifyEnabled true` for release builds and provide a minimal `proguard-rules.pro` that preserves required entry points (e.g., Hilt generated classes, Media3 service). This will protect intellectual property and reduce APK size.

---

*Generated on `$(date)` by the @research agent.*