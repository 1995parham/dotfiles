#!/usr/bin/env bash

usage() {
    echo -n "find broken links in markdown and html"
    # shellcheck disable=1004,2016
    echo '
 _            _
| |_   _  ___| |__   ___  ___
| | | | |/ __| |_ \ / _ \/ _ \
| | |_| | (__| | | |  __/  __/
|_|\__, |\___|_| |_|\___|\___|
   |___/
  '
}

main_brew() {
    require_brew lychee
}

main_pacman() {
    require_pacman lychee
}

main() {
    msg "$(lychee --version)"
}
