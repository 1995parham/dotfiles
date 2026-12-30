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
