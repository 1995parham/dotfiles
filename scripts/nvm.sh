#!/usr/bin/env bash

usage() {
    echo 'Node Version Manager - POSIX-compliant bash script to manage multiple active node.js versions'
    echo '
 _ ____   ___ __ ___
| |_ \ \ / / |_ | _ \
| | | \ V /| | | | | |
|_| |_|\_/ |_| |_| |_|
  '
}

main_pacman() {
    require_aur nvm
}

# zsh/zshrc loads nvm when /usr/share/nvm/init-nvm.sh is there
