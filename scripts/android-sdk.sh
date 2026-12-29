#!/usr/bin/env bash

usage() {
    echo -n "build android apps from the command line: jdk 17 and the android sdk"
    # shellcheck disable=1004,2016
    echo '
                 _           _     _           _ _
  __ _ _ __   __| |_ __ ___ (_) __| |  ___  __| | | __
 / _` | |_ \ / _` | |__/ _ \| |/ _` | / __|/ _` | |/ /
| (_| | | | | (_| | | | (_) | | (_| | \__ \ (_| |   <
 \__,_|_| |_|\__,_|_|  \___/|_|\__,_| |___/\__,_|_|\_\

  '
}

# android.sh has adb and the tools for a device; this one has what gradle needs to build an app.
#   openjdk@17: the android gradle plugin asks for jdk 17. it is keg-only, so it does not replace
#               the openjdk@21 of java.sh; the justfile of each app points JAVA_HOME at it.
main_brew() {
    require_brew openjdk@17
    require_brew_cask android-commandlinetools

    export JAVA_HOME="${JAVA_HOME:-$(brew --prefix openjdk@17)}"
    export ANDROID_HOME="${ANDROID_HOME:-$(brew --prefix)/share/android-commandlinetools}"
}

main() {
    # the versions the apps compile against (elcuaderno/daftar-android, `just doctor`).
    local packages=("platform-tools" "platforms;android-37.2" "build-tools;37.0.0")

    # the emulator tests what needs a whole phone: an update over an older release, a signing key, a
    # permission. google_apis, not google_apis_playstore: only the first lets `adb root` read app data.
    local api="36" abi="arm64-v8a" image=""
    [[ "$(uname -m)" == "x86_64" ]] && abi="x86_64"
    if yes_or_no "android-sdk" "Install the emulator with Android 16 (about 2.5 GB to download)?"; then
        image="system-images;android-${api};google_apis;${abi}"
        packages+=("emulator" "${image}")
    fi

    # sdkmanager from the cask is a link in homebrew's bin, so it cannot find the sdk by itself and
    # ignores ANDROID_HOME: without --sdk_root it stops with "Could not determine SDK root".
    # gradle refuses to build before the licenses are accepted, with an error that does not say so.
    # a process substitution, not a pipe: `yes` dies of SIGPIPE, which pipefail reports as a failure.
    msg "accept the android sdk licenses"
    sdkmanager --sdk_root="${ANDROID_HOME}" --licenses < <(yes) >/dev/null

    msg "install ${packages[*]} in ${ANDROID_HOME}"
    sdkmanager --sdk_root="${ANDROID_HOME}" --install "${packages[@]}"

    [[ -n "${image}" ]] || return 0

    # one device to start with: `emulator -avd android-36`, with -no-window for a test in a terminal.
    local avd="android-${api}"
    if [[ -f "${ANDROID_AVD_HOME:-${HOME}/.android/avd}/${avd}.ini" ]]; then
        msg "the emulator ${avd} exists already"
        return 0
    fi
    msg "create the emulator ${avd}"
    ANDROID_SDK_ROOT="${ANDROID_HOME}" avdmanager create avd --name "${avd}" --package "${image}" --device pixel_9 < <(echo no)
}
