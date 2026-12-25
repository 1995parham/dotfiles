#!/usr/bin/env bash

usage() {
    echo "ssh configuration of sanador: one Touch ID opens GitHub for 4 hours, per account"
}

main_brew() {
    return 0
}

main() {
    # the folder of the ControlPath sockets; ssh does not make it
    mkdir -p "$HOME/.ssh/sockets"
    chmod 700 "$HOME/.ssh" "$HOME/.ssh/sockets"

    linker "ssh" "${root:?}/ssh/config" "$HOME/.ssh/config"
    dotfile "git" "gitconfig-personal"
}
