#!/usr/bin/env bash

usage() {
    echo "update git submodule to its latest"

    # shellcheck disable=1004,2016
    echo '
                 _       _
 _   _ _ __   __| | __ _| |_ ___
| | | | |_ \ / _` |/ _` | __/ _ \
| |_| | |_) | (_| | (_| | ||  __/
 \__,_| .__/ \__,_|\__,_|\__\___|
      |_|
  '
}

main_pacman() {
    return 0
}

main_apt() {
    return 0
}

main_brew() {
    return 0
}

main_xbps() {
    return 0
}

main_pkg() {
    return 0
}

main() {
    # -S signs the squash commit too: git subtree makes it with commit-tree, which does not read
    # commit.gpgSign, and a branch rule that requires signed commits refuses the push without it.
    git subtree pull -S --prefix scripts/lib https://github.com/1995parham/dotfiles.lib.git main --squash
}
