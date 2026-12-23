# Gradle System Report

**Project:** AeonFlux Android Client
**Generated on:** 2026-08-19

---

## 1. Overview of Build Pipeline

The Android project follows the standard **Gradle Android application** pipeline with the following stages:

1. **Initialization** – Gradle reads the **Version Catalog** (`gradle/libs.versions.toml`) and resolves plugins.
2. **Configuration** – The `app/build.gradle` script configures the Android plugin, Java 17 compatibility, NDK/External CMake build, and enables view binding.
3. **Dependency Resolution** – All libraries are declared via the version catalog (`libs.*`). Gradle resolves them from Maven Central / Google Maven.
4. **Compilation** – Java sources are compiled with `javac` (Java 17). Native C++ code is built via CMake (`src/main/cpp`), using NDK r28c (`28.2.13676358`) with 16 KB page alignment (`-Wl,-z,max-page-size=16384`).
5. **Static Analysis** – Custom tasks `pmdCheck` and `checkstyleCheck` run after compilation (part of the `verification` group).
6. **Packaging** – Resources, assets, and compiled code are packaged into an APK/AAB. Release builds enable R8 (`minifyEnabled true`, `shrinkResources true`) with `app/proguard-rules.pro` and emit native `SYMBOL_TABLE` debug symbols.
7. **Testing** – Unit tests (`testImplementation`) and Android instrumented tests (`androidTestImplementation`).
8. **Publishing / Installation** – The resulting APK can be installed on devices/emulators.

---

## 2. Core Dependencies

| Category | Library (Gradle alias) | Maven Coordinates | Purpose |
|----------|------------------------|-------------------|---------|
| AndroidX Core | `libs.androidx.core.ktx` | `androidx.core:core-ktx:1.12.0` | Kotlin extensions for core Android APIs |
| AppCompat | `libs.androidx.appcompat` | `androidx.appcompat:appcompat:1.6.1` | Compatibility support for older Android versions |
| Material Design | `libs.material` | `com.google.android.material:material:1.11.0` | Material UI components |
| Layout | `libs.androidx.constraintlayout` | `androidx.constraintlayout:constraintlayout:2.1.4` | ConstraintLayout UI system |
| RecyclerView | `libs.androidx.recyclerview` | `androidx.recyclerview:recyclerview:1.3.2` | List UI component |
| SwipeRefreshLayout | `libs.androidx.swiperefreshlayout` | `androidx.swiperefreshlayout:swiperefreshlayout:1.1.0` | Pull‑to‑refresh UI |
| Lifecycle | `libs.androidx.lifecycle.viewmodel` / `libs.androidx.lifecycle.livedata` | `androidx.lifecycle:lifecycle-viewmodel:2.7.0`<br>`androidx.lifecycle:lifecycle-livedata:2.7.0` | MVVM ViewModel and LiveData |
| Room (Database) | `libs.room.runtime` | `androidx.room:room-runtime:2.6.1` | SQLite abstraction with compile‑time verification |
| Room Compiler | `libs.room.compiler` | `androidx.room:room-compiler:2.6.1` | Annotation processor for Room |
| Hilt (DI) | `libs.hilt.android` | `com.google.dagger:hilt-android:2.56.2` | Dependency injection framework |
| Hilt Compiler | `libs.hilt.compiler` | `com.google.dagger:hilt-compiler:2.56.2` | Annotation processor for Hilt |
| WorkManager | `libs.androidx.work.runtime` | `androidx.work:work-runtime:2.9.0` | Background work scheduling |
| Media3 (ExoPlayer) | `libs.androidx.media3.exoplayer` | `androidx.media3:media3-exoplayer:1.3.1` |
| | `libs.androidx.media3.session` | `androidx.media3:media3-session:1.3.1` |
| | `libs.androidx.media3.ui` | `androidx.media3:media3-ui:1.3.1` | Media playback, session handling, UI controls |
| Networking | `libs.okhttp` | `com.squareup.okhttp3:okhttp:4.12.0` | HTTP client |
| | `libs.retrofit` | `com.squareup.retrofit2:retrofit:2.11.0` | Type‑safe REST client |
| | `libs.retrofit.converter.gson` | `com.squareup.retrofit2:converter-gson:2.11.0` | JSON (Gson) converter for Retrofit |
| Testing | `libs.junit` | `junit:junit:4.13.2` | Unit test framework |
| | `libs.robolectric` | `org.robolectric:robolectric:4.14.1` | JVM Android test runner |
| | `androidx.test:core:1.5.0` (inline) | Android core testing utilities |
| | `libs.androidx.junit` | `androidx.test.ext:junit:1.1.5` | AndroidX JUnit extensions |
| | `libs.androidx.espresso.core` | `androidx.test.espresso:espresso-core:3.5.1` | UI instrumentation tests |

---

## 3. Version Management Strategy

- **Version Catalog (`libs.versions.toml`)** – Centralized definition of all library versions under `[versions]`. Each library entry in `[libraries]` references a version via `version.ref = "<key>"` (or an explicit version).
- **Gradle Version Catalog** is imported automatically via the `libs` accessor in the module `build.gradle` (e.g., `implementation libs.androidx.core.ktx`).
- **Plugin Versions** – Declared in the `[plugins]` section of the same TOML file, enabling consistent plugin versions across the project (`android-application` and `hilt-android`).
- **Single‑Source‑of‑Truth** – Updating a version requires editing only the TOML file; all modules automatically pick up the change.

---

## 4. Plugins and Custom Build Logic

| Plugin | Application | Version source |
|--------|-------------|----------------|
| `com.android.application` | Android application plugin – provides `android {}` DSL, build variants, signing, etc. | `libs.plugins.android-application` (AGP 8.13.2, Gradle wrapper 8.13) |
| `com.google.dagger.hilt.android` | Hilt DI integration – generates Dagger components and annotation processing. | `libs.plugins.hilt-android` (Hilt 2.56.2) |
| `pmd` | Static code analysis (Java) – custom task `pmdCheck`. Configured with tool version 7.0.0 and custom ruleset at `config/pmd/pmd.xml`. | Built‑in Gradle plugin ID `pmd` |
| `checkstyle` | Static code analysis – task `checkstyleCheck`. Uses version 10.12.5 and configuration at `config/checkstyle/checkstyle.xml`. | Built‑in Gradle plugin ID `checkstyle` |

**Custom Tasks**
- `pmdCheck` (type `Pmd`) – runs PMD on `src/main/java`, produces XML & HTML reports.
- `checkstyleCheck` (type `Checkstyle`) – analogous for Checkstyle.
- Both tasks belong to the `verification` group and have `ignoreFailures = true` to avoid breaking the build on violations.

**External Native Build**
- `externalNativeBuild` with **CMake** (`src/main/cpp/CMakeLists.txt`).
- NDK version **28.2.13676358** (r28c), `cppFlags` set to `-std=c++17`, and STL set to `c++_shared`, with 16 KB page alignment (`-Wl,-z,max-page-size=16384`).
- ABI filters: `arm64-v8a`, `armeabi-v7a`, `x86_64`, `x86`.

**Other Build Features**
- `viewBinding true` – generates binding classes for XML layouts.
- Java compatibility set to **Java 17** (both source and target).
- `minSdk 26`, `compileSdk 36`, `targetSdk 36`.
- Room schema export configured via `room.schemaLocation` (`app/schemas`).

---

## 5. High‑Level Build Architecture Diagram (PlantUML)

```puml
@startuml
skinparam backgroundColor #F9F9F9

package "Gradle" {
  [Version Catalog] as VC
  [App Module] as AM
  [Android Plugin] as AP
  [Hilt Plugin] as HP
  [PMD] as PMD
  [Checkstyle] as CS
  [CMake] as CMake
}

VC --> AM : provides library coordinates
AM --> AP : apply plugin
AM --> HP : apply plugin
AM --> PMD : custom task
AM --> CS : custom task
AM --> CMake : externalNativeBuild
AP --> "Android SDK" : compile, package
HP --> "Dagger/Hilt" : DI code gen
CMake --> "NDK" : native build

@enduml
```

*(The `.puml` file can be generated separately if needed.)*

---

## 6. Validation & Test Strategy

- **Static Analysis** – `./gradlew pmdCheck checkstyleCheck` should succeed with reports under `build/reports/`.
- **Unit Tests** – `./gradlew test` runs JUnit & Robolectric tests.
- **Instrumentation Tests** – `./gradlew connectedAndroidTest` runs Espresso UI tests.
- **Native Build Verification** – `./gradlew assembleDebug` ensures CMake builds the native libraries.
- **Version Consistency** – `./gradlew dependencies --configuration implementation` can be used to audit resolved versions; they must match the catalog.

---

## 7. Conclusions

The Gradle configuration leverages modern **Version Catalogs** for dependency version centralization, integrates **Hilt** for DI, defines custom **PMD** and **Checkstyle** verification tasks, and supports native C++ code via **CMake**. The build pipeline is deterministic, test‑driven, and ready for CI integration.

---
