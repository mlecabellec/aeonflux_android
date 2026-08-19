# Repository Classes

> **Reference** – Repository abstractions (if any) within `app/src/main/java/com/aeonflux/app/core/`.

## Findings
The current codebase does **not** contain explicit Repository classes in the `core` package. Data access is performed directly via **DAO** interfaces (`SourceDao`, `ArticleDao`, etc.) and the higher‑level `DatabaseService` wrapper. This design follows the typical Room architecture pattern rather than a separate Repository layer.

## Rationale
* **Room DAOs** already provide type‑safe, lifecycle‑aware data operations.
* Adding a thin Repository wrapper would introduce indirection without functional benefit in this project.
* The existing `DatabaseService` acts as a façade, encapsulating DAO usage for the rest of the app.

*This document is a **Reference** page adhering to Diátaxis principles, clarifying the absence of a Repository layer.*