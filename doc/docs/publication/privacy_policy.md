# Privacy Policy — AeonFlux Android Client

**Effective Date:** December 23, 2026  
**Application:** AeonFlux (`com.aeonflux.app`)

---

## 1. Overview
AeonFlux is an offline-first, open-source RSS feed reader and podcast player. We respect your privacy and designed AeonFlux so that your subscriptions, articles, media playback state, and speech-to-text transcripts stay strictly on your device.

## 2. Data We Collect
**We do not collect, transmit, sell, or share any personal data.**

* **No user accounts or sign-in required.**
* **No analytics, telemetry, crash-reporting trackers, or advertising SDKs.**
* **No developer backend servers.** AeonFlux never sends your feed list, reading history, bookmarks, or audio data to us.

## 3. On-Device Data Storage
All application data is stored locally on your Android device inside the app's private storage (Room SQLite database and app files directory), including:
* Subscribed RSS/Atom feed URLs, labels, and downloaded article content.
* Application settings (such as feed refresh interval).
* Cached audio/transcript segments generated locally via the on-device OpenAI Whisper (`whisper.cpp`) engine.

All speech-to-text transcription runs **100% locally on your device**. No audio is uploaded to any cloud speech API.

## 4. Third-Party Network Connections
When you add an RSS feed, import an OPML file, open an article in the embedded WebView or Private WebView, or stream a podcast episode, your device connects **directly** to the third-party publisher or media host specified by the URL you chose. Those third-party websites and media hosts operate under their own privacy policies and may log standard HTTP request metadata (such as your IP address and user agent).

* **Private WebView Mode:** Disables JavaScript by default and clears WebView cache, history, form data, and cookies upon entry and exit.

## 5. Permissions Used
* **`INTERNET` & `ACCESS_NETWORK_STATE`**: Required to fetch RSS/Atom feeds, load web articles, and stream user-selected podcast media.
* **`POST_NOTIFICATIONS`** *(optional, runtime permission on Android 13+)*: Used only to display media playback status controls when playing audio/video.

## 6. Data Retention & Deletion
Because all data is stored exclusively on your device, you have full control over it:
* Clear WebView cookies and storage anytime via **Settings → Clear Browser Cache & Cookies**.
* Delete all local feeds, articles, and settings anytime by clearing app storage in Android Settings or uninstalling AeonFlux.

## 7. Children's Privacy
AeonFlux is not directed to children under the age of 13 and does not knowingly collect personal information from anyone.

## 8. Changes to This Policy
If this Privacy Policy is updated in a future release, the revised version and effective date will be published at this URL and bundled in release notes.

## 9. Contact
For privacy questions or support, please contact the developer via the support email listed on the AeonFlux Google Play Store listing or via the project repository.
