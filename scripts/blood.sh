#!/usr/bin/env bash

usage() {
    echo "blood - a general-purpose language that compiles to native code and WebAssembly (pre-alpha)"

    # shellcheck disable=1004,2016
    echo '
 _     _                 _
| |__ | | ___   ___   __| |
| |_ \| |/ _ \ / _ \ / _` |
| |_) | | (_) | (_) | (_| |
|_.__/|_|\___/ \___/ \__,_|
  '
}

# no package manager has blood yet. its installer checks the SHA-256 of the release, keeps each
# version in ~/.blood/toolchains and links ~/.blood/bin/blood to the newest one. it changes no
# startup file, so PATH comes from the shared ones here. running it again is how it updates.
blood_install() {
    local installer

    if ! installer="$(curl -fsSL https://blood-lang.org/install.sh)"; then
        msg "cannot download the blood installer from blood-lang.org" "error"
        return 1
    fi

    action "blood" "curl -fsSL https://blood-lang.org/install.sh | sh"
    if ! PATH="${HOME}/.blood/bin:${PATH}" sh -s <<<"${installer}"; then
        msg "the blood installer failed" "error"
        return 1
    fi
}

# blood links its programs with clang: 16 or newer, 18 on linux arm64.

main_brew() {
    # apple's clang comes with the command line tools, which homebrew itself needs
    blood_install
}

main_pacman() {
    require_pacman clang
    blood_install
}

main_apt() {
    require_apt clang
    blood_install
}

main() {
    msg "$("${HOME}/.blood/bin/blood" --version)" "success"
}
