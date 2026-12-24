#!/usr/bin/env bash
# ==============================================================================
# [CS-0010] [CS-0040] AeonFlux Full Go-Offline / Build / Test / Package Script
# Reference: TSK-20261223-001
#
# Comprehensive, fault-tolerant Android distribution pipeline:
#   1. Environment & toolchain discovery (with optional auto-repair)
#   2. Go-offline dependency gathering & offline-first execution with fallback
#   3. Static analysis (Checkstyle, PMD, Android Lint)
#   4. Unit & optional connected instrumentation tests
#   5. Keystore / signing resolution (real parent keystore, CI, or dummy)
#   6. Packaging (AAB / APK for debug, release, or all variants)
#   7. Google Play compliance (CS-0040), 16 KB ELF alignment & signature checks
#   8. Distribution artifact collection & detailed summary
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SCRIPT_NAME="$(basename "$0")"

# ------------------------------------------------------------------------------
# Default Configuration
# ------------------------------------------------------------------------------
PROFILE="release"
OFFLINE_MODE="auto"         # auto | offline | online
GO_OFFLINE_ONLY=false
DO_CLEAN=false
VARIANT="release"           # debug | release | all
FORMAT="aab"                # aab | apk | both
RUN_TESTS=true
RUN_CONNECTED_TESTS=false
RUN_CHECKSTYLE=true
RUN_PMD=true
RUN_LINT=true
RUN_VERIFY=true
AUTO_SETUP=true
KEYSTORE_MODE="auto"        # auto | real | dummy | ci
REQUIRE_REAL_KEYSTORE=false
PACKAGE_NAME=""             # auto-resolved from applicationId in app/build.gradle
DIST_DIR=""
GRADLE_CACHE_DIR="${GRADLE_USER_HOME:-$HOME/.gradle}"
MAX_WORKERS="${AEONFLUX_MAX_WORKERS:-}"
USE_DAEMON=false
CONTINUE_ON_ERROR=false
DRY_RUN=false
VERBOSE=false
DEBUG_LOGS=false
QUIET=false
NO_COLOR=false
LOG_FILE=""
START_EPOCH="$(date +%s)"

# Runtime state
TOTAL_STEPS=8
CURRENT_STEP=0
EFFECTIVE_OFFLINE=false
GRADLE_CMD=""
WARNINGS_COUNT=0
ERRORS_COUNT=0
BUILT_ARTIFACTS=()
STEP_RESULTS=()

# ------------------------------------------------------------------------------
# Colors & Logging
# ------------------------------------------------------------------------------
init_colors() {
    if [ "$NO_COLOR" = true ] || [ ! -t 1 ]; then
        C_RESET="" C_BOLD="" C_DIM="" C_RED="" C_GREEN="" C_YELLOW="" C_BLUE="" C_CYAN=""
    else
        C_RESET="\033[0m"
        C_BOLD="\033[1m"
        C_DIM="\033[2m"
        C_RED="\033[0;31m"
        C_GREEN="\033[0;32m"
        C_YELLOW="\033[0;33m"
        C_BLUE="\033[0;34m"
        C_CYAN="\033[0;36m"
    fi
}

log_raw() {
    local msg="$1"
    if [ -n "$LOG_FILE" ]; then
        # Strip ANSI escape codes when writing to log file
        printf '%s\n' "$msg" | sed -E 's/\x1B\[[0-9;]*[mK]//g' >> "$LOG_FILE"
    fi
    printf '%b\n' "$msg"
}

info() {
    [ "$QUIET" = true ] && return 0
    log_raw "${C_BLUE}[INFO]${C_RESET} $*"
}

debug_log() {
    if [ "$VERBOSE" = true ] || [ "$DEBUG_LOGS" = true ]; then
        log_raw "${C_DIM}[DBG ]${C_RESET} $*"
    fi
}

ok() {
    [ "$QUIET" = true ] && return 0
    log_raw "${C_GREEN}[OK]  ${C_RESET} $*"
}

warn() {
    WARNINGS_COUNT=$((WARNINGS_COUNT + 1))
    log_raw "${C_YELLOW}[WARN]${C_RESET} $*" >&2
}

err() {
    ERRORS_COUNT=$((ERRORS_COUNT + 1))
    log_raw "${C_RED}[ERR] ${C_RESET} $*" >&2
}

step_banner() {
    CURRENT_STEP=$((CURRENT_STEP + 1))
    local title="$1"
    local now
    now="$(date '+%H:%M:%S')"
    log_raw ""
    log_raw "${C_CYAN}${C_BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${C_RESET}"
    log_raw "${C_CYAN}${C_BOLD}[STEP ${CURRENT_STEP}/${TOTAL_STEPS}]${C_RESET} ${C_BOLD}${title}${C_RESET} ${C_DIM}(${now})${C_RESET}"
    log_raw "${C_CYAN}${C_BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${C_RESET}"
}

record_step() {
    local label="$1"
    local status="$2"
    local detail="${3:-}"
    STEP_RESULTS+=("${status}|${label}|${detail}")
}

run_cmd() {
    local cmd_str
    printf -v cmd_str '%q ' "$@"
    debug_log "Executing: $cmd_str"
    if [ "$DRY_RUN" = true ]; then
        info "[DRY-RUN] $cmd_str"
        return 0
    fi
    if [ -n "$LOG_FILE" ]; then
        "$@" 2>&1 | tee -a "$LOG_FILE"
        return "${PIPESTATUS[0]}"
    else
        "$@"
    fi
}

# ------------------------------------------------------------------------------
# Help & Usage
# ------------------------------------------------------------------------------
show_help() {
    cat <<EOF
Usage: $SCRIPT_NAME [OPTIONS]

Full go-offline, build, test, compliance-check, and packaging script for
AeonFlux Android distribution.

Profiles / Presets:
  --profile <name>          Preset configuration:
                              release       Build release AAB + unit tests + CS-0040 verify (default)
                              android-ready Full Play-ready gate: clean, all static checks, tests,
                                            release AAB+APK, CS-0040 verify, signature check
                              debug         Fast debug APK build + unit tests (skips release checks)
                              ci            Mirrors GitHub/Gitea CI pipeline
                              offline-prep  Gather all Gradle/Android dependencies for offline use
                              test-only     Static analysis + unit tests only (no packaging)
  --android-ready           Shorthand for --profile android-ready
  --debug                   Shorthand for --profile debug
  --go-offline              Shorthand for --profile offline-prep (prefetch all deps & exit)
  --test-only               Shorthand for --profile test-only

Offline & Dependency Management:
  --auto-offline            Try offline mode first; if cache is incomplete, gather deps online
                            and continue (default)
  --offline                 Force Gradle --offline strictly (fail if cache is incomplete)
  --online                  Force online mode (do not pass --offline)
  --gradle-cache <dir>      Override GRADLE_USER_HOME cache directory (default: $GRADLE_CACHE_DIR)
  --auto-setup              Auto-install missing SDK/NDK/CMake or android-kit if missing (default)
  --no-auto-setup           Fail fast if required SDK/NDK/JDK tools are missing

Build Variants & Packaging:
  --variant <v>             Build variant: debug | release | all (default: $VARIANT)
  --format <fmt>            Output format: aab | apk | both (default: $FORMAT)
  --clean                   Run Gradle clean before/with build tasks
  --no-clean                Incremental build without clean (default)
  --package-name <id>       Override output artifact base name (default: applicationId from app/build.gradle)
  --dist-dir <dir>          Copy built AAB/APK/mapping/symbols to <dir> (e.g. ./dist)

Tests & Verification:
  --test / --no-test        Run / skip JVM unit tests (default: run)
  --connected-test          Also run connectedDebugAndroidTest if device/emulator attached
  --checkstyle / --no-checkstyle   Run / skip checkstyleCheck
  --pmd / --no-pmd          Run / skip pmdCheck
  --lint / --no-lint        Run / skip lintDebug
  --verify / --no-verify    Run / skip CS-0040 Play compliance & 16 KB ELF check

Signing & Keystore:
  --keystore-mode <mode>    auto | real | dummy | ci (default: $KEYSTORE_MODE)
  --require-real-keystore   Fail if no real upload keystore is configured (CS-0040.7)

Execution & Logging:
  --max-workers <N>         Limit Gradle workers (e.g. 1 or 2 for low-RAM machines)
  --daemon / --no-daemon    Enable or disable Gradle daemon (default: --no-daemon)
  --continue                Pass --continue to Gradle to collect all failures
  -v, --verbose             Verbose logging (passes --info to Gradle)
  -d, --debug-logs          Debug logging (passes --debug --stacktrace to Gradle)
  -q, --quiet               Minimal output
  --no-color                Disable ANSI colors
  --dry-run                 Print steps and commands without executing builds
  --log-file <path>         Tee full output to log file
  -h, --help                Show this help message

Examples:
  # 1. Try offline release build + test + CS-0040 compliance (auto-gathers deps if needed):
  ./helpers/$SCRIPT_NAME

  # 2. Populate offline caches for all variants & tools:
  ./helpers/$SCRIPT_NAME --go-offline

  # 3. Full Android Play-ready release verification with real keystore & dist export:
  ./helpers/$SCRIPT_NAME --android-ready --require-real-keystore --dist-dir ./dist

  # 4. Fast debug build & test with verbose logs:
  ./helpers/$SCRIPT_NAME --debug --verbose

  # 5. Strict air-gapped offline CI build:
  ./helpers/$SCRIPT_NAME --profile ci --offline
EOF
}

# ------------------------------------------------------------------------------
# Argument Parsing
# ------------------------------------------------------------------------------
apply_profile() {
    local p="$1"
    case "$p" in
        release)
            VARIANT="release"; FORMAT="aab"; RUN_TESTS=true
            RUN_CHECKSTYLE=true; RUN_PMD=true; RUN_LINT=true; RUN_VERIFY=true
            ;;
        android-ready)
            VARIANT="release"; FORMAT="both"; DO_CLEAN=true; RUN_TESTS=true
            RUN_CHECKSTYLE=true; RUN_PMD=true; RUN_LINT=true; RUN_VERIFY=true
            ;;
        debug)
            VARIANT="debug"; FORMAT="apk"; RUN_TESTS=true
            RUN_CHECKSTYLE=false; RUN_PMD=false; RUN_LINT=false; RUN_VERIFY=false
            ;;
        ci)
            VARIANT="release"; FORMAT="aab"; RUN_TESTS=true
            RUN_CHECKSTYLE=true; RUN_PMD=true; RUN_LINT=true; RUN_VERIFY=true
            KEYSTORE_MODE="ci"
            ;;
        offline-prep)
            GO_OFFLINE_ONLY=true; OFFLINE_MODE="online"
            VARIANT="all"; FORMAT="both"; RUN_TESTS=true
            RUN_CHECKSTYLE=true; RUN_PMD=true; RUN_LINT=true; RUN_VERIFY=false
            ;;
        test-only)
            VARIANT="debug"; FORMAT="none"; RUN_TESTS=true
            RUN_CHECKSTYLE=true; RUN_PMD=true; RUN_LINT=true; RUN_VERIFY=false
            ;;
        *)
            echo "Unknown profile: $p" >&2
            exit 2
            ;;
    esac
}

parse_args() {
    # First pass for --profile / shorthand presets so explicit flags afterward override them
    local args=("$@")
    local i=0
    while [ $i -lt ${#args[@]} ]; do
        case "${args[$i]}" in
            --profile)
                i=$((i + 1))
                [ $i -lt ${#args[@]} ] || { echo "Missing argument for --profile" >&2; exit 2; }
                PROFILE="${args[$i]}"
                apply_profile "$PROFILE"
                ;;
            --android-ready)
                PROFILE="android-ready"; apply_profile "$PROFILE" ;;
            --debug)
                PROFILE="debug"; apply_profile "$PROFILE" ;;
            --go-offline)
                PROFILE="offline-prep"; apply_profile "$PROFILE" ;;
            --test-only)
                PROFILE="test-only"; apply_profile "$PROFILE" ;;
        esac
        i=$((i + 1))
    done

    # Second pass for all options
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -h|--help)
                show_help
                exit 0
                ;;
            --profile)
                shift 2 ;;
            --android-ready|--debug|--go-offline|--test-only)
                shift ;;
            --auto-offline)
                OFFLINE_MODE="auto"; shift ;;
            --offline)
                OFFLINE_MODE="offline"; shift ;;
            --online)
                OFFLINE_MODE="online"; shift ;;
            --gradle-cache)
                GRADLE_CACHE_DIR="${2:?Missing path for --gradle-cache}"; shift 2 ;;
            --auto-setup)
                AUTO_SETUP=true; shift ;;
            --no-auto-setup)
                AUTO_SETUP=false; shift ;;
            --variant)
                VARIANT="${2:?Missing value for --variant}"
                case "$VARIANT" in debug|release|all) ;; *) echo "Invalid --variant: $VARIANT" >&2; exit 2 ;; esac
                shift 2 ;;
            --format)
                FORMAT="${2:?Missing value for --format}"
                case "$FORMAT" in aab|apk|both|none) ;; *) echo "Invalid --format: $FORMAT" >&2; exit 2 ;; esac
                shift 2 ;;
            --clean)
                DO_CLEAN=true; shift ;;
            --no-clean)
                DO_CLEAN=false; shift ;;
            --package-name)
                PACKAGE_NAME="${2:?Missing value for --package-name}"; shift 2 ;;
            --dist-dir)
                DIST_DIR="${2:?Missing path for --dist-dir}"; shift 2 ;;
            --test)
                RUN_TESTS=true; shift ;;
            --no-test)
                RUN_TESTS=false; shift ;;
            --connected-test)
                RUN_CONNECTED_TESTS=true; shift ;;
            --checkstyle)
                RUN_CHECKSTYLE=true; shift ;;
            --no-checkstyle)
                RUN_CHECKSTYLE=false; shift ;;
            --pmd)
                RUN_PMD=true; shift ;;
            --no-pmd)
                RUN_PMD=false; shift ;;
            --lint)
                RUN_LINT=true; shift ;;
            --no-lint)
                RUN_LINT=false; shift ;;
            --verify)
                RUN_VERIFY=true; shift ;;
            --no-verify)
                RUN_VERIFY=false; shift ;;
            --keystore-mode)
                KEYSTORE_MODE="${2:?Missing value for --keystore-mode}"
                case "$KEYSTORE_MODE" in auto|real|dummy|ci) ;; *) echo "Invalid --keystore-mode: $KEYSTORE_MODE" >&2; exit 2 ;; esac
                shift 2 ;;
            --require-real-keystore)
                REQUIRE_REAL_KEYSTORE=true
                KEYSTORE_MODE="real"
                shift ;;
            --max-workers)
                MAX_WORKERS="${2:?Missing number for --max-workers}"; shift 2 ;;
            --daemon)
                USE_DAEMON=true; shift ;;
            --no-daemon)
                USE_DAEMON=false; shift ;;
            --continue)
                CONTINUE_ON_ERROR=true; shift ;;
            -v|--verbose)
                VERBOSE=true; shift ;;
            -d|--debug-logs)
                DEBUG_LOGS=true; VERBOSE=true; shift ;;
            -q|--quiet)
                QUIET=true; shift ;;
            --no-color)
                NO_COLOR=true; shift ;;
            --dry-run)
                DRY_RUN=true; shift ;;
            --log-file)
                LOG_FILE="${2:?Missing path for --log-file}"
                mkdir -p "$(dirname "$LOG_FILE")"
                : > "$LOG_FILE"
                shift 2 ;;
            *)
                echo "Unknown option: $1" >&2
                echo "Run '$SCRIPT_NAME --help' for usage." >&2
                exit 2
                ;;
        esac
    done
}

# ------------------------------------------------------------------------------
# Step 1: Environment & Toolchain Discovery / Auto-Repair
# ------------------------------------------------------------------------------
detect_sdk_dir() {
    local candidates=(
        "${ANDROID_HOME:-}"
        "${ANDROID_SDK_ROOT:-}"
        "$HOME/android-kit/sdk"
        "$HOME/Android/Sdk"
        "/opt/android-sdk"
        "/usr/local/android-sdk"
    )
    for dir in "${candidates[@]}"; do
        if [ -n "$dir" ] && [ -d "$dir" ]; then
            echo "$dir"
            return 0
        fi
    done
    return 1
}

detect_java_home() {
    local candidates=(
        "${JAVA_HOME:-}"
        "$HOME/android-kit/jdk"
        "/usr/lib/jvm/java-17-openjdk-amd64"
        "/usr/lib/jvm/temurin-17-jdk-amd64"
        "/usr/lib/jvm/java-17-openjdk"
    )
    for dir in "${candidates[@]}"; do
        if [ -n "$dir" ] && [ -x "$dir/bin/java" ]; then
            echo "$dir"
            return 0
        fi
    done
    if command -v java >/dev/null 2>&1; then
        local java_bin
        java_bin="$(readlink -f "$(command -v java)")"
        dirname "$(dirname "$java_bin")"
        return 0
    fi
    return 1
}

step_prepare_environment() {
    step_banner "Environment, Toolchain & SDK Verification"
    cd "$ROOT_DIR"

    # Activate local android-kit if present and ANDROID_HOME/JAVA_HOME not already set
    if [ -f "$SCRIPT_DIR/activate_env.sh" ] && [ -d "$HOME/android-kit" ]; then
        debug_log "Sourcing helpers/activate_env.sh..."
        # shellcheck disable=SC1091
        source "$SCRIPT_DIR/activate_env.sh" >/dev/null 2>&1 || true
    fi

    # 1. Check basic POSIX/CLI utilities
    local missing_tools=()
    for tool in bash grep awk sed find unzip; do
        if ! command -v "$tool" >/dev/null 2>&1; then
            missing_tools+=("$tool")
        fi
    done
    if [ ${#missing_tools[@]} -gt 0 ]; then
        err "Missing required system tools: ${missing_tools[*]}"
        record_step "Environment" "FAIL" "Missing tools: ${missing_tools[*]}"
        exit 1
    fi

    # 2. Resolve JAVA_HOME
    if ! resolved_java="$(detect_java_home)"; then
        if [ "$AUTO_SETUP" = true ] && [ "$OFFLINE_MODE" != "offline" ] && [ -x "$SCRIPT_DIR/android_kit_setup.sh" ]; then
            warn "JDK not found. Attempting auto-setup via helpers/android_kit_setup.sh..."
            run_cmd "$SCRIPT_DIR/android_kit_setup.sh" || true
            resolved_java="$(detect_java_home || true)"
        fi
    fi

    if [ -z "${resolved_java:-}" ] || [ ! -x "${resolved_java}/bin/java" ]; then
        err "Java JDK 17+ not found. Set JAVA_HOME or run ./helpers/android_kit_setup.sh"
        record_step "Environment" "FAIL" "JDK missing"
        exit 1
    fi
    export JAVA_HOME="$resolved_java"
    export PATH="$JAVA_HOME/bin:$PATH"
    local java_ver
    java_ver="$(java -version 2>&1 | head -n 1)"
    ok "Java: $JAVA_HOME ($java_ver)"

    # 3. Resolve ANDROID_HOME / ANDROID_SDK_ROOT
    local resolved_sdk=""
    resolved_sdk="$(detect_sdk_dir || true)"
    if [ -z "$resolved_sdk" ]; then
        if [ "$AUTO_SETUP" = true ] && [ "$OFFLINE_MODE" != "offline" ] && [ -x "$SCRIPT_DIR/android_kit_setup.sh" ]; then
            warn "Android SDK not found. Attempting auto-setup via helpers/android_kit_setup.sh..."
            run_cmd "$SCRIPT_DIR/android_kit_setup.sh" || true
            resolved_sdk="$(detect_sdk_dir || true)"
        fi
    fi

    if [ -z "$resolved_sdk" ]; then
        err "Android SDK not found. Set ANDROID_HOME or run ./helpers/android_kit_setup.sh"
        record_step "Environment" "FAIL" "Android SDK missing"
        exit 1
    fi
    export ANDROID_HOME="$resolved_sdk"
    export ANDROID_SDK_ROOT="$resolved_sdk"
    export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"
    ok "Android SDK: $ANDROID_HOME"

    # 4. Ensure local.properties points to ANDROID_HOME if missing
    if [ ! -f "$ROOT_DIR/local.properties" ]; then
        warn "local.properties missing; generating with sdk.dir=$ANDROID_HOME"
        if [ "$DRY_RUN" = false ]; then
            printf 'sdk.dir=%s\n' "$ANDROID_HOME" > "$ROOT_DIR/local.properties"
        fi
    else
        debug_log "local.properties present: $(cat "$ROOT_DIR/local.properties" | tr '\n' ' ')"
    fi

    # 5. Check required SDK components (compileSdk 36, build-tools 36.0.0, NDK 28.2.13676358, CMake 3.22.1)
    local missing_sdk_pkgs=()
    [ -d "$ANDROID_HOME/platforms/android-36" ] || missing_sdk_pkgs+=("platforms;android-36")
    [ -d "$ANDROID_HOME/build-tools/36.0.0" ] || missing_sdk_pkgs+=("build-tools;36.0.0")
    [ -f "$ANDROID_HOME/ndk/28.2.13676358/source.properties" ] || missing_sdk_pkgs+=("ndk;28.2.13676358")
    [ -d "$ANDROID_HOME/cmake/3.22.1" ] || missing_sdk_pkgs+=("cmake;3.22.1")

    if [ ${#missing_sdk_pkgs[@]} -gt 0 ]; then
        warn "Missing Android SDK packages: ${missing_sdk_pkgs[*]}"
        local sdkmgr=""
        for cand in "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" "$(command -v sdkmanager 2>/dev/null || true)"; do
            if [ -n "$cand" ] && [ -x "$cand" ]; then
                sdkmgr="$cand"
                break
            fi
        done

        if [ "$AUTO_SETUP" = true ] && [ "$OFFLINE_MODE" != "offline" ] && [ -n "$sdkmgr" ]; then
            info "Installing missing SDK packages via sdkmanager..."
            if [ "$DRY_RUN" = false ]; then
                yes | "$sdkmgr" --licenses >/dev/null 2>&1 || true
            fi
            if ! run_cmd "$sdkmgr" "${missing_sdk_pkgs[@]}"; then
                err "Failed to install required SDK packages: ${missing_sdk_pkgs[*]}"
                record_step "Environment" "FAIL" "SDK package install failed"
                exit 1
            fi
            ok "Installed missing SDK packages."
        else
            err "Missing SDK packages (${missing_sdk_pkgs[*]}) and cannot auto-install (offline or sdkmanager missing)."
            record_step "Environment" "FAIL" "Missing SDK packages"
            exit 1
        fi
    else
        ok "SDK components verified (android-36, build-tools 36.0.0, NDK 28.2.13676358, CMake 3.22.1)"
    fi

    # 6. Resolve Gradle Wrapper or system Gradle
    export GRADLE_USER_HOME="$GRADLE_CACHE_DIR"
    mkdir -p "$GRADLE_USER_HOME"
    if [ -f "$ROOT_DIR/gradlew" ]; then
        chmod +x "$ROOT_DIR/gradlew" 2>/dev/null || true
        GRADLE_CMD="$ROOT_DIR/gradlew"
        ok "Gradle wrapper: $GRADLE_CMD (cache: $GRADLE_USER_HOME)"
    elif command -v gradle >/dev/null 2>&1; then
        warn "./gradlew missing; falling back to system gradle ($(command -v gradle))"
        GRADLE_CMD="$(command -v gradle)"
    else
        err "Neither ./gradlew nor system gradle found."
        record_step "Environment" "FAIL" "Gradle missing"
        exit 1
    fi

    record_step "Environment" "PASS" "JDK + SDK 36 + NDK r28c + Gradle ready"
}

# ------------------------------------------------------------------------------
# Common Gradle Argument Builder
# ------------------------------------------------------------------------------
build_gradle_flags() {
    local offline_flag="$1" # true | false
    local flags=()
    [ "$USE_DAEMON" = false ] && flags+=("--no-daemon")
    [ -n "$MAX_WORKERS" ] && flags+=("--max-workers=$MAX_WORKERS")
    [ "$offline_flag" = true ] && flags+=("--offline")
    [ "$CONTINUE_ON_ERROR" = true ] && flags+=("--continue")
    if [ "$DEBUG_LOGS" = true ]; then
        flags+=("--debug" "--stacktrace")
    elif [ "$VERBOSE" = true ]; then
        flags+=("--info")
    elif [ "$QUIET" = true ]; then
        flags+=("--quiet")
    fi
    if [ "$REQUIRE_REAL_KEYSTORE" = true ]; then
        flags+=("-Paeonflux.requireRealKeystore=true")
    fi
    printf '%s\n' "${flags[@]}"
}

# ------------------------------------------------------------------------------
# Step 2: Go-Offline / Dependency Cache Check & Prefetch
# ------------------------------------------------------------------------------
gradle_cache_has_wrapper_and_deps() {
    [ -d "$GRADLE_USER_HOME/caches/modules-2" ] && [ -n "$(ls -A "$GRADLE_USER_HOME/caches/modules-2" 2>/dev/null || true)" ]
}

prefetch_all_dependencies() {
    info "Gathering all Gradle wrapper, plugin, and project dependencies into $GRADLE_USER_HOME..."
    local flags=()
    mapfile -t flags < <(build_gradle_flags false)

    # Resolving androidDependencies + test/lint/checkstyle/pmd configurations ensures
    # compile, runtime, annotationProcessor, test, lint, and static-analysis artifacts are cached.
    local prefetch_tasks=("help" ":app:androidDependencies")
    [ "$RUN_CHECKSTYLE" = true ] && prefetch_tasks+=(":app:checkstyleCheck")
    [ "$RUN_PMD" = true ] && prefetch_tasks+=(":app:pmdCheck")

    if run_cmd "$GRADLE_CMD" "${flags[@]}" "${prefetch_tasks[@]}"; then
        ok "Gradle dependencies gathered into $GRADLE_USER_HOME."
        return 0
    else
        err "Failed to gather dependencies online."
        return 1
    fi
}

step_offline_and_dependencies() {
    step_banner "Offline Mode & Dependency Resolution (mode: $OFFLINE_MODE)"

    if [ "$GO_OFFLINE_ONLY" = true ]; then
        if prefetch_all_dependencies; then
            # Also resolve debug + release compile/test classpaths so full offline builds succeed
            local flags=()
            mapfile -t flags < <(build_gradle_flags false)
            info "Prefetching debug & release unit-test/build dependency graphs..."
            run_cmd "$GRADLE_CMD" "${flags[@]}" testDebugUnitTestClasses bundleRelease --dry-run >/dev/null 2>&1 || true
            # Verify offline configuration works
            mapfile -t off_flags < <(build_gradle_flags true)
            if run_cmd "$GRADLE_CMD" "${off_flags[@]}" help >/dev/null; then
                ok "Offline readiness verified: './gradlew --offline help' succeeded."
                record_step "Go-Offline" "PASS" "All dependencies cached in $GRADLE_USER_HOME"
            else
                warn "Dependencies fetched, but offline verification returned non-zero."
                record_step "Go-Offline" "WARN" "Fetched deps, offline probe had warnings"
            fi
        else
            record_step "Go-Offline" "FAIL" "Dependency prefetch failed"
            exit 1
        fi
        return 0
    fi

    case "$OFFLINE_MODE" in
        offline)
            EFFECTIVE_OFFLINE=true
            if ! gradle_cache_has_wrapper_and_deps; then
                warn "Gradle cache ($GRADLE_USER_HOME/caches/modules-2) looks empty, but --offline was forced."
            fi
            ok "Strict offline mode enabled (--offline)."
            record_step "Dependencies" "PASS" "Strict offline mode"
            ;;
        online)
            EFFECTIVE_OFFLINE=false
            ok "Online mode enabled (network allowed)."
            record_step "Dependencies" "PASS" "Online mode"
            ;;
        auto)
            if gradle_cache_has_wrapper_and_deps; then
                info "Local Gradle cache detected. Probing offline configuration..."
                local off_flags=()
                mapfile -t off_flags < <(build_gradle_flags true)
                if [ "$DRY_RUN" = true ] || "$GRADLE_CMD" "${off_flags[@]}" help >/dev/null 2>&1; then
                    EFFECTIVE_OFFLINE=true
                    ok "Offline probe succeeded; running build in offline mode."
                    record_step "Dependencies" "PASS" "Auto-selected offline mode"
                    return 0
                fi
                warn "Offline probe failed (incomplete cache). Falling back to online dependency gathering..."
            else
                warn "No offline Gradle cache found at $GRADLE_USER_HOME. Gathering dependencies online..."
            fi

            if prefetch_all_dependencies; then
                EFFECTIVE_OFFLINE=false
                ok "Dependencies gathered; continuing build."
                record_step "Dependencies" "PASS" "Gathered missing deps online"
            else
                record_step "Dependencies" "FAIL" "Could not gather dependencies"
                exit 1
            fi
            ;;
    esac
}

# Helper to run Gradle with automatic offline->online fallback when OFFLINE_MODE=auto
run_gradle_resilient() {
    local tasks=("$@")
    local flags=()
    mapfile -t flags < <(build_gradle_flags "$EFFECTIVE_OFFLINE")

    if run_cmd "$GRADLE_CMD" "${flags[@]}" "${tasks[@]}"; then
        return 0
    fi

    if [ "$OFFLINE_MODE" = "auto" ] && [ "$EFFECTIVE_OFFLINE" = true ]; then
        warn "Gradle failed in offline mode for [${tasks[*]}]. Retrying online to fetch missing dependencies..."
        EFFECTIVE_OFFLINE=false
        mapfile -t flags < <(build_gradle_flags false)
        run_cmd "$GRADLE_CMD" "${flags[@]}" "${tasks[@]}"
        return $?
    fi
    return 1
}

# ------------------------------------------------------------------------------
# Step 3: Clean (Optional)
# ------------------------------------------------------------------------------
step_clean() {
    step_banner "Workspace Clean"
    if [ "$DO_CLEAN" = true ]; then
        if run_gradle_resilient clean; then
            ok "Project cleaned."
            record_step "Clean" "PASS" "clean succeeded"
        else
            err "Gradle clean failed."
            record_step "Clean" "FAIL" "clean failed"
            exit 1
        fi
    else
        info "Incremental build requested (--no-clean); skipping clean."
        record_step "Clean" "SKIP" "Incremental build"
    fi
}

# ------------------------------------------------------------------------------
# Step 4: Static Analysis & Android Lint
# ------------------------------------------------------------------------------
step_static_analysis() {
    step_banner "Static Analysis (Checkstyle, PMD, Android Lint)"
    local tasks=()
    [ "$RUN_CHECKSTYLE" = true ] && tasks+=("checkstyleCheck")
    [ "$RUN_PMD" = true ] && tasks+=("pmdCheck")
    [ "$RUN_LINT" = true ] && tasks+=("lintDebug")

    if [ ${#tasks[@]} -eq 0 ]; then
        info "All static analysis checks skipped."
        record_step "Static Analysis" "SKIP" "Disabled by flags"
        return 0
    fi

    if run_gradle_resilient "${tasks[@]}"; then
        ok "Static analysis passed (${tasks[*]})."
        record_step "Static Analysis" "PASS" "${tasks[*]}"
    else
        err "Static analysis failed (${tasks[*]})."
        record_step "Static Analysis" "FAIL" "${tasks[*]}"
        exit 1
    fi
}

# ------------------------------------------------------------------------------
# Step 5: Unit & Connected Tests
# ------------------------------------------------------------------------------
step_tests() {
    step_banner "Automated Tests"
    if [ "$RUN_TESTS" = false ] && [ "$RUN_CONNECTED_TESTS" = false ]; then
        info "Tests skipped (--no-test)."
        record_step "Tests" "SKIP" "Disabled by --no-test"
        return 0
    fi

    local test_tasks=()
    if [ "$RUN_TESTS" = true ]; then
        case "$VARIANT" in
            debug)   test_tasks+=("testDebugUnitTest") ;;
            release) test_tasks+=("testDebugUnitTest") ;; # Standard JVM unit tests run on debug variant
            all)     test_tasks+=("testDebugUnitTest" "testReleaseUnitTest") ;;
        esac
    fi

    if [ ${#test_tasks[@]} -gt 0 ]; then
        if run_gradle_resilient "${test_tasks[@]}"; then
            ok "Unit tests passed (${test_tasks[*]})."
        else
            err "Unit tests failed (${test_tasks[*]})."
            record_step "Tests" "FAIL" "${test_tasks[*]}"
            exit 1
        fi
    fi

    if [ "$RUN_CONNECTED_TESTS" = true ]; then
        if command -v adb >/dev/null 2>&1; then
            local device_count
            device_count="$(adb devices | awk 'NR>1 && $2=="device" {c++} END {print c+0}')"
            if [ "$device_count" -gt 0 ]; then
                info "Found $device_count connected Android device(s). Running connectedDebugAndroidTest..."
                if run_gradle_resilient connectedDebugAndroidTest; then
                    ok "Connected Android tests passed."
                else
                    err "Connected Android tests failed."
                    record_step "Tests" "FAIL" "connectedDebugAndroidTest failed"
                    exit 1
                fi
            else
                warn "No connected Android devices/emulators found; skipping connectedDebugAndroidTest."
            fi
        else
            warn "adb not found; skipping connectedDebugAndroidTest."
        fi
    fi

    record_step "Tests" "PASS" "${test_tasks[*]}"
}

# ------------------------------------------------------------------------------
# Step 6: Keystore / Signing Preparation
# ------------------------------------------------------------------------------
step_prepare_signing() {
    step_banner "Signing & Keystore Preparation (mode: $KEYSTORE_MODE)"
    if [ "$GO_OFFLINE_ONLY" = true ] || [ "$FORMAT" = "none" ] || [ "$VARIANT" = "debug" ]; then
        info "Release signing not required for variant=$VARIANT format=$FORMAT."
        record_step "Signing" "SKIP" "Not needed for $VARIANT/$FORMAT"
        return 0
    fi

    if [ ! -x "$SCRIPT_DIR/manage_keystore.sh" ]; then
        chmod +x "$SCRIPT_DIR/manage_keystore.sh" 2>/dev/null || true
    fi

    case "$KEYSTORE_MODE" in
        ci)
            info "Preparing keystore via manage_keystore.sh decode-ci..."
            if run_cmd "$SCRIPT_DIR/manage_keystore.sh" decode-ci; then
                ok "CI keystore ready."
                record_step "Signing" "PASS" "CI decode-ci"
            else
                err "CI keystore preparation failed."
                record_step "Signing" "FAIL" "decode-ci failed"
                exit 1
            fi
            ;;
        dummy)
            info "Ensuring ephemeral dummy keystore via manage_keystore.sh ensure-dummy..."
            run_cmd "$SCRIPT_DIR/manage_keystore.sh" ensure-dummy
            warn "Using ephemeral dummy keystore (DO NOT upload dummy-signed artifacts to Google Play)."
            record_step "Signing" "WARN" "Ephemeral dummy keystore"
            ;;
        real)
            if [ -n "${AEONFLUX_KEYSTORE_FILE:-}" ] || [ -f "$ROOT_DIR/keystore.properties" ] || [ -f "$(cd "$ROOT_DIR/.." && pwd)/aeonflux-keystore/keystore.properties" ]; then
                ok "Real upload keystore detected."
                record_step "Signing" "PASS" "Real upload keystore"
            else
                err "Real upload keystore required (--require-real-keystore / --keystore-mode real), but none found."
                err "Run: ./helpers/manage_keystore.sh create"
                record_step "Signing" "FAIL" "Real keystore missing"
                exit 1
            fi
            ;;
        auto)
            if [ -n "${AEONFLUX_KEYSTORE_FILE:-}" ] || [ -f "$ROOT_DIR/keystore.properties" ] || [ -f "$(cd "$ROOT_DIR/.." && pwd)/aeonflux-keystore/keystore.properties" ]; then
                ok "Real upload keystore detected."
                record_step "Signing" "PASS" "Real upload keystore"
            else
                warn "No real upload keystore found; Gradle will use ephemeral dummy keystore for batch/local build."
                record_step "Signing" "WARN" "Dummy keystore fallback"
            fi
            ;;
    esac
}

# ------------------------------------------------------------------------------
# Step 7: Build & Package for Distribution
# ------------------------------------------------------------------------------
step_package() {
    step_banner "Build & Package (variant: $VARIANT, format: $FORMAT)"
    if [ "$GO_OFFLINE_ONLY" = true ] || [ "$FORMAT" = "none" ]; then
        info "Packaging skipped (profile=$PROFILE, format=$FORMAT)."
        record_step "Package" "SKIP" "No packaging requested"
        return 0
    fi

    local pkg_tasks=()
    local add_debug=false
    local add_release=false
    case "$VARIANT" in
        debug)   add_debug=true ;;
        release) add_release=true ;;
        all)     add_debug=true; add_release=true ;;
    esac

    if [ "$add_debug" = true ]; then
        case "$FORMAT" in
            apk)  pkg_tasks+=("assembleDebug") ;;
            aab)  pkg_tasks+=("bundleDebug") ;;
            both) pkg_tasks+=("assembleDebug" "bundleDebug") ;;
        esac
    fi
    if [ "$add_release" = true ]; then
        case "$FORMAT" in
            apk)  pkg_tasks+=("assembleRelease") ;;
            aab)  pkg_tasks+=("bundleRelease") ;;
            both) pkg_tasks+=("bundleRelease" "assembleRelease") ;;
        esac
    fi

    if run_gradle_resilient "${pkg_tasks[@]}"; then
        ok "Packaging completed (${pkg_tasks[*]})."
    else
        err "Packaging failed (${pkg_tasks[*]})."
        record_step "Package" "FAIL" "${pkg_tasks[*]}"
        exit 1
    fi

    # Resolve package-based artifact naming (default: applicationId from app/build.gradle)
    local pkg_name="${PACKAGE_NAME:-$(extract_gradle_value applicationId)}"
    [ -z "$pkg_name" ] && pkg_name="com.aeonflux"

    # Collect generated artifacts matching requested variant/format, naming outputs after app package
    local candidates=()
    if [ "$add_release" = true ]; then
        if [ "$FORMAT" = "aab" ] || [ "$FORMAT" = "both" ]; then
            local raw_aab="$ROOT_DIR/app/build/outputs/bundle/release/app-release.aab"
            local named_aab="$ROOT_DIR/app/build/outputs/bundle/release/${pkg_name}.aab"
            if [ -f "$raw_aab" ]; then
                [ "$DRY_RUN" = false ] && cp -f "$raw_aab" "$named_aab"
                candidates+=("$named_aab")
            elif [ "$DRY_RUN" = true ]; then
                candidates+=("$named_aab")
            fi
        fi
        if [ "$FORMAT" = "apk" ] || [ "$FORMAT" = "both" ]; then
            local raw_apk="$ROOT_DIR/app/build/outputs/apk/release/app-release.apk"
            local named_apk="$ROOT_DIR/app/build/outputs/apk/release/${pkg_name}.apk"
            if [ -f "$raw_apk" ]; then
                [ "$DRY_RUN" = false ] && cp -f "$raw_apk" "$named_apk"
                candidates+=("$named_apk")
            fi
        fi
        if [ -f "$ROOT_DIR/app/build/outputs/mapping/release/mapping.txt" ]; then
            local named_map="$ROOT_DIR/app/build/outputs/mapping/release/${pkg_name}-mapping.txt"
            [ "$DRY_RUN" = false ] && cp -f "$ROOT_DIR/app/build/outputs/mapping/release/mapping.txt" "$named_map"
            candidates+=("$named_map")
        fi
        if [ -f "$ROOT_DIR/app/build/outputs/native-debug-symbols/release/native-debug-symbols.zip" ]; then
            candidates+=("$ROOT_DIR/app/build/outputs/native-debug-symbols/release/native-debug-symbols.zip")
        fi
    fi
    if [ "$add_debug" = true ]; then
        if [ "$FORMAT" = "aab" ] || [ "$FORMAT" = "both" ]; then
            local raw_dbg_aab="$ROOT_DIR/app/build/outputs/bundle/debug/app-debug.aab"
            local named_dbg_aab="$ROOT_DIR/app/build/outputs/bundle/debug/${pkg_name}-debug.aab"
            if [ -f "$raw_dbg_aab" ]; then
                [ "$DRY_RUN" = false ] && cp -f "$raw_dbg_aab" "$named_dbg_aab"
                candidates+=("$named_dbg_aab")
            fi
        fi
        if [ "$FORMAT" = "apk" ] || [ "$FORMAT" = "both" ]; then
            local raw_dbg_apk="$ROOT_DIR/app/build/outputs/apk/debug/app-debug.apk"
            local named_dbg_apk="$ROOT_DIR/app/build/outputs/apk/debug/${pkg_name}-debug.apk"
            if [ -f "$raw_dbg_apk" ]; then
                [ "$DRY_RUN" = false ] && cp -f "$raw_dbg_apk" "$named_dbg_apk"
                candidates+=("$named_dbg_apk")
            fi
        fi
    fi
    for f in "${candidates[@]}"; do
        if [ -f "$f" ]; then
            BUILT_ARTIFACTS+=("$f")
            local sz
            sz="$(du -h "$f" | cut -f1)"
            ok "Artifact: ${f#$ROOT_DIR/} ($sz)"
        elif [ "$DRY_RUN" = true ]; then
            BUILT_ARTIFACTS+=("$f")
            ok "Artifact (dry-run): ${f#$ROOT_DIR/}"
        fi
    done

    record_step "Package" "PASS" "${#BUILT_ARTIFACTS[@]} artifact(s) produced"
}

# ------------------------------------------------------------------------------
# Step 8: Play Compliance Verification, Signature Check & Dist Export
# ------------------------------------------------------------------------------
step_verify_and_export() {
    step_banner "Compliance Verification & Distribution Export"

    if [ "$GO_OFFLINE_ONLY" = true ] || [ "$FORMAT" = "none" ]; then
        info "Verification skipped (profile=$PROFILE, format=$FORMAT)."
        record_step "Verify & Export" "SKIP" "No artifact to verify"
        return 0
    fi

    local pkg_name="${PACKAGE_NAME:-$(extract_gradle_value applicationId)}"
    [ -z "$pkg_name" ] && pkg_name="com.aeonflux"
    local release_aab="$ROOT_DIR/app/build/outputs/bundle/release/${pkg_name}.aab"
    [ -f "$release_aab" ] || release_aab="$ROOT_DIR/app/build/outputs/bundle/release/app-release.aab"
    local release_apk="$ROOT_DIR/app/build/outputs/apk/release/${pkg_name}.apk"
    [ -f "$release_apk" ] || release_apk="$ROOT_DIR/app/build/outputs/apk/release/app-release.apk"
    local target_verify=""
    [ -f "$release_aab" ] && target_verify="$release_aab" || { [ -f "$release_apk" ] && target_verify="$release_apk"; }

    if [ "$RUN_VERIFY" = true ] && [ -n "$target_verify" ]; then
        if [ -f "$SCRIPT_DIR/verify_play_compliance.sh" ]; then
            chmod +x "$SCRIPT_DIR/verify_play_compliance.sh" 2>/dev/null || true
            local verify_args=("$target_verify")
            if [ "$PROFILE" = "android-ready" ] || [ "$REQUIRE_REAL_KEYSTORE" = true ]; then
                verify_args+=("--strict")
            fi
            if run_cmd "$SCRIPT_DIR/verify_play_compliance.sh" "${verify_args[@]}"; then
                ok "CS-0040 Google Play compliance passed."
            else
                err "CS-0040 Google Play compliance failed!"
                record_step "Verify & Export" "FAIL" "CS-0040 failed"
                exit 1
            fi
        else
            warn "helpers/verify_play_compliance.sh not found; skipping CS-0040 check."
        fi

        if command -v jarsigner >/dev/null 2>&1 && [ "$DRY_RUN" = false ]; then
            if jarsigner -verify "$target_verify" >/dev/null 2>&1; then
                ok "Signature verified via jarsigner: ${target_verify#$ROOT_DIR/}"
            else
                warn "jarsigner could not verify ${target_verify#$ROOT_DIR/}"
            fi
        fi
    else
        info "Play compliance check skipped (verify=$RUN_VERIFY, release artifact present=$([ -n "$target_verify" ] && echo yes || echo no))."
    fi

    if [ -n "$DIST_DIR" ] && [ ${#BUILT_ARTIFACTS[@]} -gt 0 ]; then
        info "Exporting distribution artifacts to $DIST_DIR..."
        if [ "$DRY_RUN" = false ]; then
            mkdir -p "$DIST_DIR"
            for f in "${BUILT_ARTIFACTS[@]}"; do
                cp -f "$f" "$DIST_DIR/"
            done
        fi
        ok "Exported ${#BUILT_ARTIFACTS[@]} artifact(s) to $DIST_DIR"
    fi

    record_step "Verify & Export" "PASS" "Checks complete"
}

# ------------------------------------------------------------------------------
# Final Summary
# ------------------------------------------------------------------------------
extract_gradle_value() {
    local key="$1"
    grep -E "^\s*${key}\s*=?\s*" "$ROOT_DIR/app/build.gradle" | head -n 1 | sed -E "s/.*${key}\s*=?\s*['\"]?([^'\"]+)['\"]?.*/\1/" || true
}

artifact_role_label() {
    local file="$1"
    case "$file" in
        */bundle/release/*.aab)     echo "Release App Bundle (AAB) — Primary Google Play Store upload" ;;
        */apk/release/*.apk)        echo "Release APK — Direct sideload / QA distribution" ;;
        */bundle/debug/*.aab)       echo "Debug App Bundle (AAB) — Internal testing only" ;;
        */apk/debug/*.apk)          echo "Debug APK — Local development / QA testing" ;;
        *mapping.txt)               echo "R8 ProGuard Mapping — Upload to Play Console for crash deobfuscation" ;;
        *native-debug-symbols.zip)  echo "Native Debug Symbols — Upload to Play Console for C/C++ crash symbolication" ;;
        *)                          echo "Build Artifact" ;;
    esac
}

compute_sha256() {
    local file="$1"
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$file" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$file" | awk '{print $1}'
    else
        echo "unavailable"
    fi
}

describe_artifact_for_publication() {
    local file="$1"
    local rel_path="${file#$ROOT_DIR/}"
    local role
    role="$(artifact_role_label "$file")"
    local size_h size_bytes sha256
    size_h="$(du -h "$file" | cut -f1)"
    size_bytes="$(stat -c%s "$file" 2>/dev/null || wc -c < "$file")"
    sha256="$(compute_sha256 "$file")"

    log_raw "    ${C_BOLD}• $rel_path${C_RESET}"
    log_raw "      Role       : $role"
    if [ -n "$DIST_DIR" ]; then
        log_raw "      Exported   : $DIST_DIR/$(basename "$file")"
    fi
    log_raw "      Size       : $size_h ($size_bytes bytes)"
    log_raw "      SHA-256    : $sha256"

    if [[ "$file" == *.aab || "$file" == *.apk ]]; then
        local size_mb=$((size_bytes / 1048576))
        if [ "$size_mb" -lt 200 ]; then
            log_raw "      Play Limit : PASS (${size_mb} MB < 200 MB limit)"
        else
            log_raw "      Play Limit : FAIL (${size_mb} MB >= 200 MB limit)"
        fi

        if command -v unzip >/dev/null 2>&1; then
            local archive_entries abis
            archive_entries="$(unzip -l "$file" 2>/dev/null || true)"
            abis="$(grep -oE 'lib/(arm64-v8a|armeabi-v7a|x86_64|x86)/' <<< "$archive_entries" | cut -d'/' -f2 | sort -u | tr '\n' ',' | sed 's/,$//' || true)"
            [ -n "$abis" ] && log_raw "      Native ABIs: $abis"
            if [[ "$file" == *.aab ]] && grep -q 'BUNDLE-METADATA/com.android.tools.build.debugsymbols' <<< "$archive_entries"; then
                log_raw "      Debug Syms : Embedded in AAB (BUNDLE-METADATA/.../debugsymbols)"
            fi
        fi

        if command -v jarsigner >/dev/null 2>&1; then
            if jarsigner -verify "$file" >/dev/null 2>&1; then
                log_raw "      Signature  : VERIFIED (jarsigner)"
            else
                log_raw "      Signature  : UNVERIFIED / UNSIGNED"
            fi
        fi

        if command -v keytool >/dev/null 2>&1; then
            local cert_info cert_owner cert_sha256
            cert_info="$(LC_ALL=C keytool -printcert -jarfile "$file" 2>/dev/null || true)"
            cert_owner="$(printf '%s\n' "$cert_info" | grep -m1 -E 'Owner:|Propriétaire' | sed 's/^[[:space:]]*//' || true)"
            cert_sha256="$(printf '%s\n' "$cert_info" | grep -m1 -E 'SHA256:|SHA 256:' | sed 's/^[[:space:]]*//' || true)"
            if [ -n "$cert_owner" ]; then
                log_raw "      Cert $cert_owner"
            fi
            if [ -n "$cert_sha256" ]; then
                log_raw "      Cert $cert_sha256"
            fi
        fi
    fi
}

print_summary() {
    local end_epoch elapsed
    end_epoch="$(date +%s)"
    elapsed=$((end_epoch - START_EPOCH))

    local app_id ver_name ver_code min_sdk target_sdk compile_sdk
    app_id="$(extract_gradle_value applicationId)"
    ver_name="$(extract_gradle_value versionName)"
    ver_code="$(extract_gradle_value versionCode)"
    min_sdk="$(extract_gradle_value minSdk)"
    target_sdk="$(extract_gradle_value targetSdk)"
    compile_sdk="$(extract_gradle_value compileSdk)"

    log_raw ""
    log_raw "${C_BOLD}══════════════════════════════════════════════════════════════════════════════${C_RESET}"
    log_raw "${C_BOLD}  AEONFLUX ANDROID DISTRIBUTION PIPELINE SUMMARY${C_RESET}"
    log_raw "${C_BOLD}══════════════════════════════════════════════════════════════════════════════${C_RESET}"
    log_raw "  Profile       : $PROFILE (variant=$VARIANT, format=$FORMAT)"
    log_raw "  App Metadata  : ${app_id:-unknown} | v${ver_name:-?} (versionCode=${ver_code:-?}) | SDK ${min_sdk:-?}..${target_sdk:-?} (compileSdk=${compile_sdk:-?})"
    log_raw "  Offline Mode  : $OFFLINE_MODE (effective_offline=$EFFECTIVE_OFFLINE)"
    log_raw "  Elapsed       : ${elapsed}s | Warnings: $WARNINGS_COUNT | Errors: $ERRORS_COUNT"
    log_raw ""
    for entry in "${STEP_RESULTS[@]}"; do
        IFS='|' read -r st lbl dtl <<< "$entry"
        case "$st" in
            PASS) log_raw "  ${C_GREEN}[PASS]${C_RESET} $lbl — $dtl" ;;
            WARN) log_raw "  ${C_YELLOW}[WARN]${C_RESET} $lbl — $dtl" ;;
            SKIP) log_raw "  ${C_DIM}[SKIP]${C_RESET} $lbl — $dtl" ;;
            FAIL) log_raw "  ${C_RED}[FAIL]${C_RESET} $lbl — $dtl" ;;
        esac
    done
    if [ ${#BUILT_ARTIFACTS[@]} -gt 0 ]; then
        log_raw ""
        log_raw "  ${C_BOLD}Generated Publication Artifacts:${C_RESET}"
        for f in "${BUILT_ARTIFACTS[@]}"; do
            describe_artifact_for_publication "$f"
        done
    fi
    if [ "$VARIANT" = "release" ] || [ "$VARIANT" = "all" ]; then
        log_raw ""
        log_raw "  ${C_BOLD}Companion Publication Resources:${C_RESET}"
        if [ -f "$ROOT_DIR/PRIVACY_POLICY.md" ]; then
            log_raw "    • PRIVACY_POLICY.md"
        fi
        if [ -f "$ROOT_DIR/doc/docs/publication/play_console_declarations.md" ]; then
            log_raw "    • doc/docs/publication/play_console_declarations.md"
        fi
        if [ -f "$ROOT_DIR/doc/docs/publication/data_safety_declaration.csv" ]; then
            log_raw "    • doc/docs/publication/data_safety_declaration.csv"
        fi
        if [ -d "$ROOT_DIR/doc/docs/publication/assets" ]; then
            log_raw "    • doc/docs/publication/assets/ ($(ls -1 "$ROOT_DIR/doc/docs/publication/assets" 2>/dev/null | wc -l) store graphic files)"
        fi
    fi
    log_raw "${C_BOLD}══════════════════════════════════════════════════════════════════════════════${C_RESET}"
}

# ------------------------------------------------------------------------------
# Main
# ------------------------------------------------------------------------------
main() {
    parse_args "$@"
    init_colors

    info "AeonFlux Android Distribution Pipeline starting (profile=$PROFILE, offline=$OFFLINE_MODE)..."

    step_prepare_environment
    step_offline_and_dependencies
    step_clean
    step_static_analysis
    step_tests
    step_prepare_signing
    step_package
    step_verify_and_export

    print_summary
}

main "$@"
