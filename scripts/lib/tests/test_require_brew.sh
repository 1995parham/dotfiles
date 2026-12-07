#!/usr/bin/env bash

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=main.sh
source "${root}/../main.sh"

# brew is replaced, so the tests run on any machine. the fake knows one formula and one cask, by
# their short names, as the real brew does for a package from a tap.
sandbox=$(mktemp -d)
calls="${sandbox}/calls"
trap 'rm -rf "${sandbox}"' EXIT

brew() {
    case "$1" in
    list)
        case "${*: -1}" in
        jwt-cli | kiri) echo "${*: -1} 1.0.0" ;;
        *) return 1 ;;
        esac
        ;;
    install) echo "brew $*" >>"${calls}" ;;
    esac
}

_reset() {
    : >"${calls}"
}

test_require_brew_skips_an_installed_formula_from_a_tap() {
    _reset
    require_brew "mike-engel/jwt-cli/jwt-cli" &>/dev/null

    assert_equals "$(cat "${calls}")" ""
}

test_require_brew_installs_a_missing_formula_from_a_tap() {
    _reset
    require_brew "jwt-cli" "example/tap/missing" &>/dev/null

    assert_equals "$(cat "${calls}")" "brew install --formula example/tap/missing"
}

test_require_brew_cask_skips_an_installed_cask_from_a_tap() {
    _reset
    require_brew_cask "libracoder/kiri/kiri" &>/dev/null

    assert_equals "$(cat "${calls}")" ""
}

test_require_brew_cask_installs_a_missing_cask_from_a_tap() {
    _reset
    require_brew_cask "example/tap/missing" &>/dev/null

    assert_equals "$(cat "${calls}")" "brew install --cask example/tap/missing"
}

# shellcheck source=unit.sh
source "${root}/../unit.sh"
