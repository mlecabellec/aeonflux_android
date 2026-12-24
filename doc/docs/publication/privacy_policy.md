# Privacy Policy — AeonFlux Android Client

**Effective Date:** December 24, 2026  
**Application:** AeonFlux (`com.aeonflux`)  
**Developer / Entity:** Mickaël Le Cabellec (`mlecabellec` / AeonFlux Open Source)  
**Contact Email:** [mickael.lecabellec@gmail.com](mailto:mickael.lecabellec@gmail.com)  
**License:** Free and Open-Source Software (Apache License 2.0 — free forever, no ads, no paid tiers)

---

## 1. Scope & Core Privacy Commitment
This Privacy Policy applies to the **AeonFlux** Android application (`com.aeonflux`) distributed on Google Play and via its open-source repository. AeonFlux is a **100% free and open-source** offline-first RSS/Atom feed reader and podcast player.

* **Zero Personal Data Collection:** AeonFlux does not collect, access, or request any personal, behavioral, location, contact, financial, health/fitness, biometric, camera, microphone, SMS, call-log, or persistent device/advertising identifier (`AD_ID`) data.
* **Zero Data Transmission to Developer:** The developer operates no backend servers for AeonFlux. No personal or usage data is ever transmitted, communicated, shared, sold, or exported to the developer or any third party.
* **Zero Advertisements, Analytics, or Tracking:** AeonFlux contains no advertising SDKs, no analytics SDKs, and no third-party crash-telemetry SDKs.
* **No User Accounts:** No sign-up, login, or cloud account is required or supported.

---

## 2. Data Processed Locally On-Device
All application data is created and stored exclusively inside your device's private application storage (local SQLite Room database and app-private files directory):
* **User Subscriptions & Content:** RSS/Atom/podcast feed URLs, label groupings, and cached articles imported or added by you.
* **Local Preferences:** Application settings such as background sync interval (scheduled locally via Android WorkManager).
* **Optional Local Feed Credentials:** If you configure authenticated feeds, credentials are encrypted locally on-device using **Android KeyStore (AES-256-GCM)** and never leave your device.
* **On-Device Speech-to-Text Transcripts:** Podcast audio transcription executes **100% locally on your device** using the embedded `whisper.cpp` engine (`ggml-base.bin`). Audio is never uploaded to external speech-recognition servers.

---

## 3. Third-Party SDKs & Direct User-Initiated Network Connections
* **Third-Party SDKs:** All bundled libraries (AndroidX, Room, Hilt, WorkManager, Media3 ExoPlayer, OkHttp, Retrofit/Gson, and `whisper.cpp`) operate strictly on-device or solely to execute user-initiated HTTP/HTTPS requests. None of these libraries collect or share user data with third-party data brokers.
* **Direct Connections to User-Selected URLs:** When you add a feed URL, import an OPML file, open an article in the embedded WebView or Private WebView, or stream a podcast enclosure, your device connects **directly** to the third-party server specified by that URL. Those external servers operate under their own privacy policies and may receive standard network metadata (such as your IP address and HTTP `User-Agent`).

---

## 4. Security Measures
* **Transport Security:** Cleartext HTTP traffic is disabled (`cleartextTrafficPermitted="false"`). Production builds enforce HTTPS and trust only system Certificate Authorities.
* **Local Encryption:** Sensitive local credentials are protected with hardware-backed Android KeyStore AES-256-GCM encryption.
* **WebView Hardening:** Embedded WebViews validate strictly `http://` and `https://` URL schemes and disable local file/content access (`setAllowFileAccess(false)`, `setAllowContentAccess(false)`). **Private WebView Mode** additionally disables JavaScript by default and purges WebView cache, history, form data, and cookies upon entry and exit.

---

## 5. Android Permissions Used
AeonFlux requests only the minimum permissions required for core functionality:
* **`INTERNET` & `ACCESS_NETWORK_STATE`:** Used solely to fetch user-configured RSS/Atom feeds, load user-opened articles, and stream user-selected podcast media.
* **`POST_NOTIFICATIONS`** *(optional, Android 13+ runtime prompt)*: Used solely to display local media playback controls.

---

## 6. Data Retention & User Deletion Rights
Because AeonFlux stores no data on developer servers, you retain full, immediate control over your data:
* **No Server Retention:** Zero user data is retained on any developer or third-party server.
* **Clear Browsing Data:** Purge WebView cookies, cache, and web storage at any time via **Settings → Clear Browser Cache & Cookies**.
* **Data Portability:** Export your feed subscriptions locally at any time via **OPML Export**.
* **Complete Deletion:** Permanently delete all locally stored feeds, articles, credentials, settings, and transcripts at any time via Android **Settings → Apps → AeonFlux → Storage → Clear Storage**, or by uninstalling AeonFlux.

---

## 7. Children's Privacy
AeonFlux is not directed to children under the age of 13 and does not knowingly collect any personal information from children. Because AeonFlux allows users to subscribe to arbitrary external RSS feeds and open external web links, parental guidance is recommended for younger users.

---

## 8. Google Play Data Safety Alignment
This Privacy Policy aligns directly with AeonFlux's Google Play **Data Safety** declaration (`No user data collected` / `No user data shared`).

---

## 9. Changes to This Privacy Policy & Contact
Any updates to this Privacy Policy will be published transparently in the project's public repository and at the hosted HTML Privacy Policy URL with an updated effective date.

* **Developer Contact:** [mickael.lecabellec@gmail.com](mailto:mickael.lecabellec@gmail.com)
* **Source Code & Issue Tracker:** [https://github.com/mlecabellec/aeonflux_android](https://github.com/mlecabellec/aeonflux_android)
