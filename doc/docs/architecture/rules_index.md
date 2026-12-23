# Navigation by Project Rules & Guidelines

This index organizes the Nunki Control Panel quality gatekeepers, AI automation regulations, and coding standard constraints.

---

## 📋 Quality Standards & Code Traceability

Regulations governing task and requirements mapping:
- **Standard**: [Constraint CS-0010 Quality Standards](CS-0010.md)
  - All source code modifications must reference unique requirement (`REQ-XXXXX`), feature (`FR-XXXXX`), task (`TSK-XXXXX`), or bug fix (`FIX-XXXXX` / `BUG-XXXXX`) codes.
  - Verification includes continuous Checkstyle and PMD gatekeeper builds.

---

## 🤖 AI Agent Integration Regulations

Regulations governing AI agent code contribution, plans execution, and verification:
- **Standard**: [Constraint CS-0020 AI Agent Rules](CS-0020.md)
  - AI agents must perform step-by-step verification, log and trace modifications, draft test-covered deployment plans, and request explicit human verification before deleting or committing code.
  - Requires unit and integration tests for all generated assets.
  - **CS-0020.13 Anti-Fake Work Mandate**: Strict prohibition of simulated outputs, hardcoded template decoders, or fake mock data in production code paths. Transparent reporting of missing prerequisites required.

---

## ☕ Java Programming Standards

Regulations governing class structures, memory scopes, and type checking:
- **Standard**: [Constraint CS-0030 Java Standards](CS-0030.md)
  - Parameter defensive checks (`java.util.Objects.requireNonNull`).
  - Zero passing or returning of `null` values.
  - Bounded GC-flat object/thread pools.
  - OOP patterns for complex flows (State, Strategy, Factory).
  - Explicit types (strict exclusion of `var` syntax).
  - Bounded resources scopes (`try-with-resources`).

---

## 🚀 Google Play Compliance & Release Standards

Regulations governing Google Play Store technical requirements, security hardening, and release verification:
- **Standard**: [Constraint CS-0040 Google Play Compliance Standards](CS-0040.md)
  - Target API 36 (`compileSdk` / `targetSdk`), 16 KB memory page alignment (NDK r28+ & AGP 8.7+), and baseline 64-bit ISA safety.
  - Release R8 shrinking (`proguard-rules.pro`), adaptive launcher icons, externalized upload signing, and native debug symbols.
  - Least-privilege permissions, component export isolation, KeyStore AES-256-GCM, WebView hardening, and Room migration safety.
  - Android 15/16 edge-to-edge insets, predictive back navigation, and accurate Privacy Policy / Data Safety / license disclosures.
