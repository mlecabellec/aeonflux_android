# Cross‑Layer Integration Report

## Overview
This document describes the critical integration points between the major modules of the **AeonFlux Android** client.  The focus is on the **UI → Data**, **Media → UI**, and **Networking → Persistence** bridges, modeled as explicit *Gateways* in the PlantUML diagram `cross_layer_architecture.puml`.

---

## 1. PlantUML Diagram
The diagram visualises each layer as a package and the gateways as interfaces that mediate calls and data flow.

```
@startuml
' Define packages for each layer
package "UI Layer" as UI {
  [MainActivity]
  [UI ViewModel]
}
package "Data Layer" as Data {
  [FeedRepository]
  [UseCases]
}
package "Networking Layer" as Net {
  [Retrofit API]
  [Network Service]
}
package "Persistence Layer" as Pers {
  [Room Database]
  [FeedDao]
}
package "Media Layer" as Media {
  [PlaybackService]
  [MediaSession]
}

' Define gateways
interface "UI→Data Gateway" as UIDataGW
interface "Data→Persistence Gateway" as DataPersGW
interface "Network→Persistence Gateway" as NetPersGW
interface "Media→UI Gateway" as MediaUIGW

' Connections
UI --> UIDataGW : uses
UIDataGW --> Data : calls
Data --> DataPersGW : accesses
DataPersGW --> Pers : reads/writes
Net --> NetPersGW : syncs
NetPersGW --> Pers : updates
Media --> MediaUIGW : notifies
MediaUIGW --> UI : updates UI

' Error propagation paths (dashed red lines)
NetPersGW ..> UI : "Network error" <<error>>
DataPersGW ..> UI : "Data missing" <<error>>
MediaUIGW ..> UI : "Playback error" <<error>>
@enduml
```

*The diagram file is located at `doc/docs/reports/Architecture/cross_layer_architecture.puml`.*

---

## 2. Critical Integration Points

| Bridge | Primary Actors | Responsibilities | Typical Call Flow |
|--------|----------------|------------------|-------------------|
| **UI → Data** (`UIDataGW`) | `MainActivity`, `UI ViewModel` → `FeedRepository` | Translate UI events (e.g., pull‑to‑refresh, item click) into domain‑level use‑cases. | UI triggers `loadFeeds()`. `UIDataGW` forwards to `FeedRepository` which executes `GetFeedsUseCase`. Results are emitted via `LiveData` back to UI. |
| **Media → UI** (`MediaUIGW`) | `PlaybackService` *(manifest registration removed in `368e381`)* / playback activities → `MainActivity`/`UI ViewModel` | Propagate playback state, errors, and track changes to UI for display and controls. | Playback state is reported via `MediaSession` callbacks / player listeners to update playback controls. |
| **Networking → Persistence** (`NetPersGW`) | `Retrofit API`/`Network Service` → `Room Database` (`FeedDao`) | Persist freshly fetched feed data, cache media URLs, and update refresh timestamps. | `Network Service` fetches RSS, parses into `FeedEntity` objects, calls `NetPersGW` which writes via `FeedDao`. |

---

## 3. Error Propagation Strategy

### 3.1 General Principles
1. **Fail‑Fast, Surface‑Early** – Errors are caught at the gateway boundary and immediately reported to the consumer via a dedicated error channel (`LiveData<Error>` or callback).  
2. **Uniform Error Model** – All layers use a sealed class `Result<T>` (`Success<T>` / `Failure<Error>`) to encode outcomes.
3. **User‑Facing Feedback** – UI renders a concise, context‑aware message (e.g., *“Unable to refresh feeds – check your network.”*).
4. **Logging & Auditing** – Each gateway logs the error with `Timber` and writes a journal entry for post‑mortem analysis.

### 3.2 Specific Scenarios
| Source → Destination | Error Condition | Propagation Path | UI Reaction |
|----------------------|----------------|-------------------|-------------|
| **Network → Persistence** | HTTP 504, JSON parse failure | `NetPersGW` emits `Failure<NetworkError>` → `DataPersGW` forwards to UI via `UIDataGW` | Show *“Refresh failed – server unavailable.”* with retry button |
| **Data → UI** | Requested feed not found in DB | `DataPersGW` returns `Failure<DataMissing>` → `UIDataGW` converts to UI‑level `FeedNotFound` | Show placeholder “No feeds available.” and a *Refresh* action |
| **Media → UI** | Playback engine error (e.g., codec unsupported) | `MediaUIGW` receives `PlaybackError` → forwards to UI observer | Show toast “Playback error – cannot play this episode.” and disable controls |
| **UI → Data** | Validation error on user‑entered tag | `UIDataGW` validates → returns `Failure<ValidationError>` | Highlight offending field and display inline error message |

---

## 4. Testing Recommendations
- **Unit Tests** for each gateway verifying success and failure paths (mock collaborators, assert `Result` type). 
- **Integration Tests** using AndroidX `Room` in‑memory DB and `MockWebServer` to simulate network failures, ensuring error flows reach UI.
- **UI Tests** (Espresso) that trigger error conditions (e.g., disable network) and assert correct snackbar/toast messages.
- **Automated Diagram Rendering** in CI: run PlantUML CLI to generate PNG from `*.puml` and fail the build if rendering errors occur.

---

## 5. Maintenance Guidelines
1. **Add New Gateways** only when a new cross‑layer interaction is required; avoid direct calls between non‑adjacent layers.
2. **Update Diagram** whenever a gateway is added, removed, or its responsibility changes.
3. **Document Errors** in the gateway’s Javadoc, referencing the centralized `Error` sealed class.

---

*Prepared by the Architecture team on 2026‑08‑19.*
