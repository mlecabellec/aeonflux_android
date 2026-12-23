# Administrative & Google Play Console Publication Guide

This guide covers every administrative step, policy declaration, asset specification, and recommended field value for publishing **AeonFlux** (`com.aeonflux.app`) on the Google Play Developer Console.

---

## Step 1: Developer Account & Verification

1. **Create a Google Play Console Account:** Register with a Google account and pay the one-time **$25 USD** registration fee.
2. **Complete Identity Verification:** Verify personal identity (or organization identity + D-U-N-S number for business accounts).
3. **Merchant Profile:** Not required for a free app with no in-app purchases or subscriptions.

### Personal Account Closed Testing Mandate
For **personal developer accounts created after November 13, 2023**, Google Play enforces a mandatory testing gate before Production access is unlocked:

* **Track:** Must use the **Closed testing** track (Internal and Open testing do not count).
* **Minimum Testers:** At least **12 testers** must explicitly opt in via your opt-in link and install the app.
* **Duration:** Those 12+ testers must remain opted in **continuously for 14 consecutive days**.
* **Reset Rule:** If opted-in testers drop below 12 on any day, the 14-day clock resets.
* **Production Application:** After 14 days, you submit a Production access application summarizing tester feedback and changes made.
* *(Organization accounts are exempt from the 12-tester / 14-day gate.)*

---

## Step 2: Create the App (`All apps > Create app`)

| Field | Recommended Value | Notes |
| :--- | :--- | :--- |
| **App name** *(max 30 chars)* | `AeonFlux` | 8 chars. Do not add emojis, ALL CAPS, ranking claims (`#1`, `Best`), or keyword stuffing. |
| **Default language** | `English (United States)` | Matches current UI strings. |
| **App or game** | `App` | — |
| **Free or paid** | `Free` | **Irreversible:** a Free app cannot be changed to Paid later. |
| **Developer Program Policies** | Checked | Mandatory. |
| **US export laws** | Checked | App uses standard AES-256-GCM local encryption (`CryptographyManager`), covered under standard publicly available / local storage exemptions. |

---

## Step 3: Main Store Listing (`Grow > Store presence > Main store listing`)

### Text Fields

| Field | Limit | Recommended Value |
| :--- | :--- | :--- |
| **App name** | 30 chars | `AeonFlux` |
| **Short description** | 80 chars | `Offline-first RSS reader & podcast player with on-device Whisper transcription.` *(79 chars)* |
| **App category** | — | `News & Magazines` *(or `Productivity` to avoid News-app editorial/publisher verification)* |
| **Tags** | Up to 5 | `RSS`, `News`, `Podcasts`, `Productivity`, `Reading` |
| **Contact email** | Required (public) | Your public support email |
| **Website** | Optional | Project website or repository URL |
| **Privacy Policy URL** | Required | Public HTTPS URL (e.g., GitHub Pages or your domain) |

### Recommended Full Description *(max 4,000 chars)*

> **Policy Rule:** Only advertise features actually implemented in the published build. Do **not** mention unimplemented roadmap features (such as Bluesky, Google Cloud TTS, or Gemini summarization) until they are shipped, or Google may reject the listing as misleading.

```text
AeonFlux is an offline-first RSS feed reader and podcast player designed for privacy, speed, and full local control.

Key Features:
• Multi-Feed RSS & Atom Reader: Subscribe to RSS and Atom feeds, organize subscriptions with custom label groups, and track unread items effortlessly.
• OPML Import & Export: Migrate your existing feed subscriptions in or out at any time using standard OPML files.
• Offline-First Architecture: Articles and subscriptions are stored locally in an on-device Room database with background synchronization via WorkManager.
• Standard & Hardened Private WebView: Read full articles inside the app or open links in Private View with JavaScript disabled by default and automatic cache, history, and cookie purging on exit.
• Audio & Video Podcast Playback: Stream and play podcast episodes and media attachments with playback speed controls and seek navigation.
• On-Device Speech-to-Text Transcription: Generate synchronized transcripts locally using OpenAI Whisper (whisper.cpp) with seek-synced playback — no audio is ever sent to external servers.
• Privacy First: No account required, no ads, no analytics, and no tracking. Your data stays on your device.
```

### Graphic Asset Specifications

| Asset | Requirement | Dimensions | Format & Limits | Design Notes |
| :--- | :--- | :--- | :--- | :--- |
| **App Icon** | Required | `512 × 512 px` | 32-bit PNG (with alpha), sRGB, max 1 MB | Upload as a **full square**; Play applies rounded corners and drop shadow automatically. |
| **Feature Graphic** | Required | `1,024 × 500 px` | JPEG or 24-bit PNG (**no alpha**), max 15 MB | Keep logos/text centered in the safe zone; edges may be cropped on some surfaces. |
| **Phone Screenshots** | Required | Min side `320 px`, max `3,840 px` (aspect ratio ≤ 2.3:1; recommended `1080 × 1920 px`) | JPEG or 24-bit PNG (**no alpha**), max 8 MB each | Min **2**, max **8** (4+ recommended for store promotion). |
| **Tablet Screenshots** | Recommended | Min short edge `1,080 px`, max `7,680 px` | JPEG or 24-bit PNG (**no alpha**), max 8 MB each | 1–8 screenshots if targeting tablets / large screens. |
| **Promo Video** | Optional | YouTube URL | Public or unlisted YouTube link (no ads, not age-restricted) | — |

---

## Step 4: App Content & Policy Declarations (`Policy and programs > App content`)

| Declaration | Recommended Value / Guidance |
| :--- | :--- |
| **Privacy Policy** | Provide a publicly accessible HTTPS URL. Clearly disclose that: (1) all feeds, articles, settings, and transcripts are stored locally on the user's device; (2) network requests are made only to user-configured RSS/media URLs; (3) the developer collects no personal data, analytics, or telemetry; (4) uninstalling the app deletes all local data. |
| **App Access** | `All functionality in my app is available without any access restrictions` (no login wall). |
| **Ads** | `No, my app does not contain ads`. |
| **Content Rating (IARC)** | Complete the questionnaire truthfully: no violence, sexual content, profanity, gambling, or developer-hosted UGC. Answer **Yes** to the unrestricted web/internet content question (since users can subscribe to arbitrary RSS/web URLs via WebView). |
| **Target Audience and Content** | Select `18 and over` (or `13–15`, `16–17`, `18+`). **Do not** include children under 13 unless implementing full Families Policy compliance. |
| **News Apps** | Select `No` if positioning AeonFlux as a user-driven RSS/podcast reader tool without curated news content. *(Selecting `Yes` requires publisher ownership, editorial contact, and verification details.)* |
| **COVID-19 / Health / Government / Financial Features** | `No` / Not applicable. |
| **Data Safety** | **Does your app collect or share any of the required user data types?** → `No`. *(All data remains strictly on-device in Room; no analytics, crash-reporting, or ad SDKs transmit data off-device. Keep this synchronized with your code whenever adding any new SDK or cloud API.)* |
| **Advertising ID** | `No` (no `com.google.android.gms.permission.AD_ID` permission). |
| **Foreground Services (FGS)** | Required **only if** `FOREGROUND_SERVICE_MEDIA_PLAYBACK` remains in `AndroidManifest.xml`. If kept, you must document the media playback use case, describe user impact if interrupted, and attach an **unlisted YouTube demo video** showing background playback and notification controls. If `PlaybackService` is unused for v1.0, remove both the service and FGS permissions to avoid this declaration. |

---

## Step 5: Signing, Testing & Production Rollout

1. **Play App Signing:** Enroll in Google Play App Signing (mandatory for all new apps). Generate a local **upload keystore** (`.jks`) and store it + its passwords in a secure password manager / offline backup (never commit to Git).
2. **Build Release Bundle:** Run `./gradlew bundleRelease` to generate `app/build/outputs/bundle/release/app-release.aab`.
3. **Internal Testing & Pre-launch Report:** Upload the `.aab` to **Internal testing** first. Inspect the automated **Pre-launch report** for crashes, ANRs, accessibility issues, security alerts, and 16 KB page-size warnings.
4. **Closed Testing:** Roll out to your Closed Testing track and complete the 12-tester / 14-consecutive-day requirement (if on a personal account).
5. **Production Release:** Navigate to **Production > Create new release**, promote the validated `.aab`, add concise release notes, select countries/regions, and click **Send for review**. Review typically takes from a few hours to several days.
