#!/usr/bin/env bash

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=main.sh
source "${root}/../main.sh"

test_claude_project_dir_name_plain() {
    assert_equals "$(claude_project_dir_name "/home/parham/Documents/Git/foo")" "-home-parham-Documents-Git-foo"
}

test_claude_project_dir_name_macos() {
    assert_equals "$(claude_project_dir_name "/Users/parham/Documents/Git/foo")" "-Users-parham-Documents-Git-foo"
}

test_claude_project_dir_name_special_chars() {
    assert_equals "$(claude_project_dir_name "/home/parham/Git/a_b/c.d")" "-home-parham-Git-a-b-c-d"
}

test_claude_project_dir_name_space() {
    assert_equals "$(claude_project_dir_name "/Users/parham/Library/Application Support/rs.x")" "-Users-parham-Library-Application-Support-rs-x"
}

test_claude_project_dir_name_trailing_slash() {
    assert_equals "$(claude_project_dir_name "/home/parham/Git/foo/")" "-home-parham-Git-foo"
}

test_claude_project_dir() {
    assert_equals "$(HOME=/home/parham claude_project_dir "/home/parham/Git/foo")" "/home/parham/.claude/projects/-home-parham-Git-foo"
}

# require_claude runs against fakes for curl, bash's installer and brew, in a sandbox HOME, so the
# tests run on any machine. the fake brew knows the claude-code@latest cask.
sandbox=$(mktemp -d)
calls="${sandbox}/calls"
trap 'rm -rf "${sandbox}"' EXIT

curl() {
    echo "curl $*" >>"${calls}"
    # the installer the fake prints runs later, in bash -s, so ${calls} must stay unexpanded here.
    # shellcheck disable=SC2016
    echo 'echo "installer ran" >>"${calls}"'
}

brew() {
    case "$1" in
    list) [[ "${*: -1}" == "claude-code@latest" ]] ;;
    uninstall) echo "brew $*" >>"${calls}" ;;
    esac
}

_reset() {
    : >"${calls}"
    rm -rf "${sandbox:?}/home"
    mkdir -p "${sandbox}/home"
}

test_require_claude_installs_and_removes_the_cask() {
    _reset
    HOME="${sandbox}/home" calls="${calls}" require_claude &>/dev/null

    assert_equals "$(cat "${calls}")" "curl -fsSL https://claude.ai/install.sh
installer ran
brew uninstall --cask claude-code@latest"
}

test_require_claude_updates_a_native_install() {
    _reset
    mkdir -p "${sandbox}/home/.local/bin"
    printf '#!/usr/bin/env bash\necho "claude $*" >>"%s"\n' "${calls}" >"${sandbox}/home/.local/bin/claude"
    chmod +x "${sandbox}/home/.local/bin/claude"
    HOME="${sandbox}/home" require_claude &>/dev/null

    assert_equals "$(cat "${calls}")" "claude update
brew uninstall --cask claude-code@latest"
}

# shellcheck source=unit.sh
source "${root}/../unit.sh"
