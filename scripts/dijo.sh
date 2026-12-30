#!/usr/bin/env bash

usage() {
    echo "scriptable, curses-based, digital habit tracker"
    # shellcheck disable=2016
    echo '
     _ _ _
  __| (_|_) ___
 / _` | | |/ _ \
| (_| | | | (_) |
 \__,_|_| |\___/
      |__/
  '
}

root=${root:?"root must be set"}

main_pacman() {
    require_aur dijo-1995parham
}

main_brew() {
    require_brew 1995parham/tap/dijo

    # dijo has its own directory on macOS. the habits stay in the same place as
    # on Linux, where the tmuxp layouts look for them.
    local data="$HOME/.local/share/dijo"

    mkdir -p "$data"
    linker "dijo" "$data" "$HOME/Library/Application Support/rs.nerdypepper.dijo"
}

main() {
    return 0
}

main_parham() {
    local data="$HOME/.local/share/dijo"

    # an empty directory, from main_brew or the first run of dijo, is in the way
    # of the clone. rmdir leaves a directory that has files in it.
    if [[ ! -e "$data/.git" ]]; then
        rmdir "$data/archive" 2>/dev/null || true
        rmdir "$data" 2>/dev/null || true

        if [[ -d "$data" ]]; then
            msg "$data has habits that are not in git, move them away to clone parham-alvani/habits" "error"
            return 1
        fi
    fi

    clone "git@github.com:parham-alvani/habits" "$HOME/.local/share" "dijo"

    # clone reports a failure but does not return it
    if [[ ! -e "$data/.git" ]]; then
        mkdir -p "$data"
        msg "could not clone parham-alvani/habits" "error"
        return 1
    fi
}
