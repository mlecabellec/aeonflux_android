#!/usr/bin/env bash
# ===============================================================================
#   ▲ E O N F L U X // A N D R O I D - K I T  E N V I R O N M E N T  A C T I V A T O R
#   [CS-0010] [CS-0040.1] [CS-0040.2] Reference: TSK-20261223-001
# ===============================================================================
# Source this file to activate the development environment:
#   source helpers/activate_env.sh

export ANDROID_KIT="${ANDROID_KIT:-$HOME/android-kit}"
export JAVA_HOME="${JAVA_HOME:-$ANDROID_KIT/jdk}"
export GRADLE_HOME="${GRADLE_HOME:-$ANDROID_KIT/gradle}"
export ANDROID_HOME="${ANDROID_HOME:-$ANDROID_KIT/sdk}"
export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-$ANDROID_HOME}"

# [CS-0040.2] Prefer NDK r28c (28.2.13676358) for mandatory 16 KB page alignment
if [ -f "${ANDROID_HOME}/ndk/28.2.13676358/source.properties" ]; then
    export ANDROID_NDK_ROOT="${ANDROID_HOME}/ndk/28.2.13676358"
elif [ -d "${ANDROID_HOME}/ndk" ]; then
    export ANDROID_NDK_ROOT="$(find "${ANDROID_HOME}/ndk" -name "source.properties" 2>/dev/null | sort -V | tail -n 1 | xargs -r dirname)"
fi

if [ -z "${ANDROID_NDK_ROOT:-}" ] && [ -d "${HOME}/Android/Sdk/ndk" ]; then
    export ANDROID_NDK_ROOT="$(find "${HOME}/Android/Sdk/ndk" -name "source.properties" 2>/dev/null | sort -V | tail -n 1 | xargs -r dirname)"
fi
export ANDROID_AVD_HOME="${ANDROID_AVD_HOME:-$ANDROID_KIT/avd}"

# Prepend kit binaries to PATH
export PATH="$ANDROID_KIT/bin:$JAVA_HOME/bin:$GRADLE_HOME/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"

# Aliases
alias studio="$ANDROID_KIT/android-studio"
alias gradlew-kit="$ANDROID_KIT/gradle.sh"
alias pixel5="$ANDROID_KIT/start-pixel5.sh"
alias pixel8="$ANDROID_KIT/start-pixel8.sh"

if [ -t 1 ]; then
    echo -e "\033[38;2;0;255;255m\033[1m▲ [AEONFLUX ANDROID-KIT ACTIVE]\033[0m"
    echo -e "\033[38;2;0;191;255m  • JAVA_HOME   :\033[0m $JAVA_HOME"
    echo -e "\033[38;2;0;191;255m  • ANDROID_HOME:\033[0m $ANDROID_HOME"
    echo -e "\033[38;2;0;191;255m  • NDK_ROOT    :\033[0m ${ANDROID_NDK_ROOT:-unset}"
    echo -e "\033[38;2;0;191;255m  • GRADLE_HOME :\033[0m $GRADLE_HOME"
fi
