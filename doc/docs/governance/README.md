# AeonFlux Android Governance Index

This directory details coding rules and static quality checks.

## Guidelines & Rules

* **Java Code Convention:** Strict Java 17 syntax checks, avoiding any Kotlin code in src.
* **Linters:** PMD and Checkstyle are enforced in the Java build files.
* **Testing:** Minimally 85% line coverage is targeted on core components.

## Related Configuration Files

* [Java Android Rules (CS-0030)](../architecture/CS-0030.md) - Java 17 coding standards (`.antigravity/rules/01-java-android-rules.md`).
* [Clean Code & Quality Rules (CS-0010)](../architecture/CS-0010.md) - Design pattern and traceability guidelines (`.antigravity/rules/03-architecture-clean-code.md`).
* [AI & Testing Enforcement Rules (CS-0020)](../architecture/CS-0020.md) - Quality targets and empirical verification standards (`.antigravity/rules/04-testing-enforcement.md`).

