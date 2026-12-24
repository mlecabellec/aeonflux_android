#!/usr/bin/env bash
# ==============================================================================
# [CS-0010] [CS-0040] AeonFlux Google Play Compliance & 16 KB Alignment Verifier
# Reference: TSK-20261223-001
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ARTIFACT_PATH="$ROOT_DIR/app/build/outputs/bundle/release/app-release.aab"
STRICT_MODE=false

for arg in "$@"; do
    case "$arg" in
        --strict) STRICT_MODE=true ;;
        *)        ARTIFACT_PATH="$arg" ;;
    esac
done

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

    # 8. [Play Console] Mandatory arm64-v8a 64-bit ABI & embedded native debug symbols
    AAB_ENTRIES="$(unzip -l "$ARTIFACT_PATH" 2>/dev/null || true)"
    if grep -q 'lib/arm64-v8a/' <<< "$AAB_ENTRIES"; then
        pass "Play Console: 64-bit arm64-v8a ABI present in artifact"
    else
        fail "Play Console: Missing mandatory 64-bit arm64-v8a ABI in artifact"
    fi
    if [[ "$ARTIFACT_PATH" == *.aab ]]; then
        if grep -q 'BUNDLE-METADATA/com.android.tools.build.debugsymbols/' <<< "$AAB_ENTRIES"; then
            pass "Play Console: Native debug symbols embedded in AAB (BUNDLE-METADATA/.../debugsymbols)"
        else
            warn "Play Console: No native debug symbols embedded in AAB"
        fi
    fi

    # 9. [Play Console] Signature & non-dummy upload key verification
    if command -v jarsigner >/dev/null 2>&1; then
        if jarsigner -verify "$ARTIFACT_PATH" >/dev/null 2>&1; then
            pass "Play Console: Archive signature verified via jarsigner"
        else
            fail "Play Console: Archive signature verification failed (jarsigner)"
        fi
    fi
    if command -v keytool >/dev/null 2>&1; then
        CERT_OUT="$(LC_ALL=C keytool -printcert -jarfile "$ARTIFACT_PATH" 2>/dev/null || true)"
        if printf '%s\n' "$CERT_OUT" | grep -qE 'AeonFlux CI Dummy|Android Debug'; then
            if [ "$STRICT_MODE" = true ]; then
                fail "Play Console (--strict): Artifact signed with dummy/debug certificate (cannot upload to Play)"
            else
                warn "Play Console: Artifact signed with dummy/debug certificate (DO NOT upload to Play)"
            fi
        elif printf '%s\n' "$CERT_OUT" | grep -q 'Owner:'; then
            pass "Play Console: Signed with non-dummy upload certificate"
        fi
    fi

    # 10. [Play Console] bundletool validate if available
    if [[ "$ARTIFACT_PATH" == *.aab ]] && command -v bundletool >/dev/null 2>&1; then
        if bundletool validate --bundle="$ARTIFACT_PATH" >/dev/null 2>&1; then
            pass "Play Console: bundletool validate passed"
        else
            fail "Play Console: bundletool validate failed"
        fi
    fi
else
    warn "Artifact not found at $ARTIFACT_PATH (skipping binary size & ELF alignment check)"
fi

# 11. [Play Console] Package ID, versionCode, versionName & R8 mapping
APP_ID=$(grep -E '^\s*applicationId\s*=?\s*' "$ROOT_DIR/app/build.gradle" | head -n 1 | sed -E "s/.*applicationId\s*=?\s*['\"]([^'\"]+)['\"].*/\1/" || true)
VER_CODE=$(grep -E '^\s*versionCode\s*=?\s*[0-9]+' "$ROOT_DIR/app/build.gradle" | head -n 1 | sed -E 's/.*versionCode\s*=?\s*([0-9]+).*/\1/' || true)
VER_NAME=$(grep -E '^\s*versionName\s*=?\s*' "$ROOT_DIR/app/build.gradle" | head -n 1 | sed -E "s/.*versionName\s*=?\s*['\"]([^'\"]+)['\"].*/\1/" || true)
if [ -n "$APP_ID" ] && [[ "$APP_ID" != com.example.* ]] && [[ "$APP_ID" == *.* ]]; then
    pass "Play Console: Valid applicationId=$APP_ID (versionName=${VER_NAME:-?}, versionCode=${VER_CODE:-?})"
else
    fail "Play Console: Invalid or placeholder applicationId='$APP_ID'"
fi
if [ "${VER_CODE:-0}" -ge 1 ] && [ -n "$VER_NAME" ]; then
    pass "Play Console: versionCode=$VER_CODE (>= 1) and versionName='$VER_NAME'"
else
    fail "Play Console: Invalid versionCode='${VER_CODE:-}' or empty versionName"
fi
if [ -s "$ROOT_DIR/app/build/outputs/mapping/release/mapping.txt" ]; then
    pass "Play Console: R8 deobfuscation mapping.txt present and non-empty"
else
    warn "Play Console: Release R8 mapping.txt not found (run bundleRelease first)"
fi

# 12. [Play Console] Merged release manifest audit (debuggable, AD_ID, restricted permissions)
MERGED_RELEASE_MANIFEST="$ROOT_DIR/app/build/intermediates/merged_manifest/release/processReleaseMainManifest/AndroidManifest.xml"
AUDIT_MANIFEST="$MANIFEST"
[ -f "$MERGED_RELEASE_MANIFEST" ] && AUDIT_MANIFEST="$MERGED_RELEASE_MANIFEST"

if grep -q 'android:debuggable="true"' "$AUDIT_MANIFEST"; then
    fail "Play Console: android:debuggable=\"true\" found in $(basename "$AUDIT_MANIFEST")"
else
    pass "Play Console: android:debuggable is not enabled in $(basename "$AUDIT_MANIFEST")"
fi
if grep -q 'com.google.android.gms.permission.AD_ID' "$AUDIT_MANIFEST"; then
    fail "Play Console: AD_ID permission found in manifest (conflicts with declarations.json)"
else
    pass "Play Console: No AD_ID permission declared (matches declarations.json)"
fi
RESTRICTED_PERMS=$(grep -oE 'android\.permission\.(READ_MEDIA_[A-Z]+|MANAGE_EXTERNAL_STORAGE|QUERY_ALL_PACKAGES|REQUEST_INSTALL_PACKAGES|ACCESS_FINE_LOCATION|ACCESS_BACKGROUND_LOCATION|CAMERA|RECORD_AUDIO|FOREGROUND_SERVICE_[A-Z_]+|SCHEDULE_EXACT_ALARM|USE_EXACT_ALARM)' "$AUDIT_MANIFEST" | sort -u | tr '\n' ',' | sed 's/,$//' || true)
if [ -n "$RESTRICTED_PERMS" ]; then
    warn "Play Console: Restricted/sensitive permissions detected ($RESTRICTED_PERMS) — ensure Play Console declarations match"
else
    pass "Play Console: Zero restricted/sensitive permissions in manifest"
fi

# 13. [Play Console] Store policy & graphic assets presence
if [ -s "$ROOT_DIR/PRIVACY_POLICY.md" ] && \
   [ -s "$ROOT_DIR/doc/docs/publication/data_safety_declaration.csv" ] && \
   [ -s "$ROOT_DIR/doc/docs/publication/assets/play_store_icon_512x512.png" ] && \
   [ -s "$ROOT_DIR/doc/docs/publication/assets/feature_graphic_1024x500.png" ]; then
    pass "Play Console: Privacy policy, Data Safety CSV, and core store graphics present"
else
    warn "Play Console: One or more store listing/policy files missing under PRIVACY_POLICY.md / doc/docs/publication/"
fi

echo "=== Verification Summary: $FAILURES failure(s) ==="
exit "$FAILURES"
