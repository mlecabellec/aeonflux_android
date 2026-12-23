# Google Play Console Declarations — AeonFlux

**Application ID:** `com.aeonflux.app`  
**Model:** Free & Open-Source Forever (Apache License 2.0)  
**Machine-Readable Source of Truth:** [`declarations.json`](declarations.json)  
**Data Safety CSV Import File:** [`data_safety_declaration.csv`](data_safety_declaration.csv)  
**Privacy Policy:** [`privacy_policy.md`](privacy_policy.md) (mirrored at repository root `PRIVACY_POLICY.md`)

> **Important Note on Repository Files vs. Play Console Web Forms:**  
> Google Play does **not** read declaration files automatically from an Android `.aab` or Git repository — almost all declarations are completed in the **Google Play Console web UI** (with the sole exception of the **Data Safety form**, which supports **CSV import** via `data_safety_declaration.csv`). All declarations are tracked here and in `declarations.json` as our permanent, version-controlled audit record.

---

## 1. Core App & Monetization Declarations

| Play Console Field | Declared Value | Basis / Rationale |
| :--- | :--- | :--- |
| **App or Game** | `App` | RSS/Atom & Podcast Reader client. |
| **Pricing** | `Free` *(forever)* | Free and Open-Source Software (Apache License 2.0); no paid downloads, no IAP, no subscriptions. |
| **Ads** | `No, my app does not contain ads` | Zero ad SDKs, zero banners/interstitials, zero sponsorship injections. |
| **Advertising ID (`AD_ID`)** | `No` | App does not declare `com.google.android.gms.permission.AD_ID` and does not access Advertising ID. |
| **App Access** | `All functionality is available without special access` | No login, no account creation, no paywall, no restricted test credentials required. |

---

## 2. Privacy, Data Safety & Health Declarations

| Play Console Section / Question | Declared Value | Basis / Rationale |
| :--- | :--- | :--- |
| **Privacy Policy URL** | Public HTTPS URL hosting `PRIVACY_POLICY.md` / `privacy_policy.md` | Required by Google Play for all apps (even when collecting zero data). |
| **Data Safety — Collect or share any required user data types?** | **`No`** | Zero personal data collection, zero communication to developer servers, zero third-party SDK sharing, zero personal data export. All Room DB data and Whisper transcripts stay strictly on-device. |
| **Data Safety — CSV Import** | Upload `doc/docs/publication/data_safety_declaration.csv` | Directly pre-fills the "No data collected / No data shared" declaration in Play Console. |
| **Health Apps** | `My app does not have any health features` | Zero health, medical, fitness, or biometric data collected, accessed, or processed. |
| **Financial Features** | `My app doesn't provide any financial features` | Not a banking, lending, crypto, or payment application. |
| **Government Apps** | `No` | Independent open-source project; not affiliated with any government agency. |
| **News Apps** | `No` *(user-driven aggregator tool)* | AeonFlux does not publish or curate news content; users supply their own RSS/OPML URLs. |

---

## 3. Target Audience & Content Rating (IARC) — Important Play Policy Guidance

Your goal is **no artificial audience limitation** (open to general audiences, zero mature/violent/ad content). Because Google Play enforces two separate forms here, fill them as follows:

### A. Content Rating (IARC Questionnaire)
* **Category:** `Utility, Productivity, Communication, or Other`
* **Violence / Sexual Content / Profanity / Gambling / Controlled Substances:** `No` to all.
* **User-to-user interaction / Sharing personal info / Location sharing:** `No` to all.
* **Unrestricted Internet / Web Browser Access:** Answer **`Yes`** (because AeonFlux lets users add arbitrary RSS URLs and open arbitrary web pages in `WebViewActivity` / `PrivateWebViewActivity`).
  * *Expected Result:* **Everyone / PEGI 3** with **"Parental Guidance Recommended"** (standard rating for RSS readers and web browsers like Firefox, Feeder, AntennaPod).

### B. Target Audience and Content
> **Google Play Policy Nuance (Critical):**  
> Selecting age bands **under 13** (`5 and under`, `6–8`, `9–12`) triggers Google's **Families Policy**, which applies strict child-directed review rules and **can reject apps that embed an unrestricted WebView** capable of browsing arbitrary third-party URLs.
>
> * **Recommended Play Console Selection (to avoid Families Policy rejection while keeping the app broadly available with no age gate):** Select **`13–15`, `16–17`, `18 and over`** (and answer **"No"** to *"Could your store listing unintentionally appeal to children?"*).
> * If you strictly select **`All ages (including under 13)`**, be prepared for Google Play to request Families Policy compliance review regarding unrestricted third-party WebView navigation.

---

## 4. Technical & Security Declarations

| Play Console Section | Declared Value | Basis / Rationale |
| :--- | :--- | :--- |
| **Foreground Services (FGS)** | `Not applicable` *(no FGS permissions in manifest)* | Unused `FOREGROUND_SERVICE*` permissions were removed in `TSK-20261223-001`. |
| **Sensitive Permissions (Location, Camera, Mic, Contacts, SMS, Storage)** | `None requested` | Manifest declares only `INTERNET`, `ACCESS_NETWORK_STATE`, and runtime `POST_NOTIFICATIONS`. |
| **US Export Compliance** | Standard publicly available / local encryption exemption | App uses standard Android KeyStore AES-256-GCM strictly for local on-device credential protection (`CryptographyManager`). |
| **App Signing** | `Google Play App Signing` (enabled) | Local upload keystore managed outside Git via `helpers/manage_keystore.sh`. |
