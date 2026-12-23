#!/usr/bin/env bash
# ==============================================================================
# [CS-0010] [CS-0040] AeonFlux Google Play Compliance & 16 KB Alignment Verifier
# Reference: TSK-20261223-001
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ARTIFACT_PATH="${1:-$ROOT_DIR/app/build/outputs/bundle/release/app-release.aab}"

FAILURES=0

pass() { echo "[PASS] $1"; }
warn() { echo "[WARN] $1"; }
fail() { echo "[FAIL] $1"; FAILURES=$((FAILURES + 1)); }

echo "=== [CS-0040] Google Play Compliance Verification ==="

# 1. [CS-0040.1] Target & Compile SDK >= 36
COMPILE_SDK=$(grep -E '^\s*compileSdk\s*=?\s*[0-9]+' "$ROOT_DIR/app/build.gradle" | sed -E 's/.*compileSdk\s*=?\s*([0-9]+).*/\1/' | head -n 1 || echo 0)
TARGET_SDK=$(grep -E '^\s*targetSdk\s*=?\s*[0-9]+' "$ROOT_DIR/app/build.gradle" | sed -E 's/.*targetSdk\s*=?\s*([0-9]+).*/\1/' | head -n 1 || echo 0)
if [ "${COMPILE_SDK:-0}" -ge 36 ] && [ "${TARGET_SDK:-0}" -ge 36 ]; then
    pass "CS-0040.1: compileSdk=$COMPILE_SDK, targetSdk=$TARGET_SDK (>= 36)"
else
    fail "CS-0040.1: compileSdk=$COMPILE_SDK, targetSdk=$TARGET_SDK (expected >= 36)"
fi

# 2. [CS-0040.5] R8 Shrinking & ProGuard rules
if grep -qE '^\s*minifyEnabled\s*=?\s*true' "$ROOT_DIR/app/build.gradle" && \
   grep -qE '^\s*shrinkResources\s*=?\s*true' "$ROOT_DIR/app/build.gradle" && \
   [ -f "$ROOT_DIR/app/proguard-rules.pro" ]; then
    pass "CS-0040.5: minifyEnabled=true, shrinkResources=true, proguard-rules.pro present"
else
    fail "CS-0040.5: Release R8 shrinking or proguard-rules.pro missing"
fi

# 3. [CS-0040.3] CMake 16 KB linker flag & baseline ISA safety
CMAKE_FILE="$ROOT_DIR/app/src/main/cpp/CMakeLists.txt"
if grep -q 'max-page-size=16384' "$CMAKE_FILE"; then
    pass "CS-0040.2: CMakeLists.txt sets -Wl,-z,max-page-size=16384"
else
    fail "CS-0040.2: CMakeLists.txt missing -Wl,-z,max-page-size=16384"
fi
if grep -qE '\+fp16|\+dotprod|-mavx|-mfma' "$CMAKE_FILE"; then
    fail "CS-0040.3: Non-baseline ISA flags detected in CMakeLists.txt (SIGILL risk)"
else
    pass "CS-0040.3: Baseline ABI ISA flags verified in CMakeLists.txt"
fi

# 4. [CS-0040.8] [CS-0040.9] [CS-0040.11] Manifest checks
MANIFEST="$ROOT_DIR/app/src/main/AndroidManifest.xml"
if grep -q 'android:icon="@mipmap/ic_launcher"' "$MANIFEST" && grep -q 'android:roundIcon="@mipmap/ic_launcher_round"' "$MANIFEST"; then
    pass "CS-0040.8: Adaptive launcher icons declared in AndroidManifest.xml"
else
    fail "CS-0040.8: Missing android:icon or android:roundIcon in AndroidManifest.xml"
fi
EXPORTED_COUNT=$(grep -c 'android:exported="true"' "$MANIFEST" || true)
if [ "$EXPORTED_COUNT" -eq 1 ]; then
    pass "CS-0040.11: Only launcher activity is android:exported=\"true\""
else
    fail "CS-0040.11: Found $EXPORTED_COUNT exported components in AndroidManifest.xml (expected 1)"
fi

# 5. [CS-0040.12] Network Security Config checks
NET_SEC="$ROOT_DIR/app/src/main/res/xml/network_security_config.xml"
if grep -q 'cleartextTrafficPermitted="false"' "$NET_SEC"; then
    pass "CS-0040.12: Cleartext traffic disabled in network_security_config.xml"
else
    fail "CS-0040.12: cleartextTrafficPermitted=\"false\" not found"
fi
if awk '/<base-config/,/<\/base-config>/' "$NET_SEC" | grep -q 'src="user"'; then
    fail "CS-0040.12: User CA certificates trusted inside <base-config> (must be in <debug-overrides>)"
else
    pass "CS-0040.12: Production <base-config> trusts system CAs only"
fi

# 6. [CS-0040.16] No destructive Room fallback
if grep -q 'fallbackToDestructiveMigration' "$ROOT_DIR/app/src/main/java/com/aeonflux/app/core/database/DatabaseModule.java"; then
    fail "CS-0040.16: fallbackToDestructiveMigration() still present in DatabaseModule.java"
else
    pass "CS-0040.16: Room DatabaseModule free of destructive migration fallback"
fi

# 7. [CS-0040.2] [CS-0040.4] Inspect built AAB/APK for size & 16 KB ELF LOAD alignment
if [ -f "$ARTIFACT_PATH" ]; then
    SIZE_BYTES=$(stat -c%s "$ARTIFACT_PATH")
    SIZE_MB=$((SIZE_BYTES / 1048576))
    if [ "$SIZE_MB" -lt 200 ]; then
        pass "CS-0040.4: Artifact size is ${SIZE_MB} MB (< 200 MB Play Store limit)"
    else
        fail "CS-0040.4: Artifact size is ${SIZE_MB} MB (>= 200 MB Play Store limit)"
    fi

    READELF_BIN="$(command -v readelf || command -v llvm-readelf || find "${ANDROID_HOME:-$HOME/android-kit/sdk}/ndk" -name llvm-readelf 2>/dev/null | head -n 1 || true)"
    if [ -n "$READELF_BIN" ]; then
        TMP_DIR="$(mktemp -d)"
        trap 'rm -rf "$TMP_DIR"' EXIT
        unzip -q "$ARTIFACT_PATH" '*.so' -d "$TMP_DIR" || true
        SO_COUNT=0
        while IFS= read -r so_file; do
            SO_COUNT=$((SO_COUNT + 1))
            BAD_LOADS=$("$READELF_BIN" -lW "$so_file" | awk '$1 == "LOAD" { align = $NF; if (strtonum(align) < 16384) print align }')
            if [ -n "$BAD_LOADS" ]; then
                fail "CS-0040.2: 64-bit native library not 16 KB aligned: ${so_file#$TMP_DIR/} (align: $BAD_LOADS)"
            else
                pass "CS-0040.2: 16 KB ELF LOAD alignment verified: ${so_file#$TMP_DIR/}"
            fi
        done < <(find "$TMP_DIR" -type f -name '*.so' \( -path '*/arm64-v8a/*' -o -path '*/x86_64/*' \) | sort)

        if [ "$SO_COUNT" -eq 0 ]; then
            warn "No 64-bit .so libraries found inside $ARTIFACT_PATH"
        fi
    else
        warn "Neither readelf nor llvm-readelf found; skipping binary ELF alignment check"
    fi
else
    warn "Artifact not found at $ARTIFACT_PATH (skipping binary size & ELF alignment check)"
fi

echo "=== Verification Summary: $FAILURES failure(s) ==="
exit "$FAILURES"
