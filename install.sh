#!/bin/bash
set -eu

program_name=$0

usage() {
    echo "usage: $program_name [-y] [-h]"
    echo "  -y   yes to all prompts"
    echo "  -h   display help"
}

yes_to_all=0

# global variable that points to dotfiles root directory
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=SCRIPTDIR/scripts/lib/message.sh
source "$root/scripts/lib/message.sh"
# shellcheck source=SCRIPTDIR/scripts/lib/linker.sh
source "$root/scripts/lib/linker.sh"
# shellcheck source=SCRIPTDIR/scripts/lib/header.sh
source "$root/scripts/lib/header.sh"

message "pre" "home directory found at $HOME"

message "pre" "dotfiles found at $root"

while getopts "yh" argv; do
    case $argv in
    y)
        yes_to_all=1
        ;;
    h)
        usage
        exit
        ;;
    *)
        usage
        exit 1
        ;;
    esac
done
export yes_to_all

requirements=(bash zsh tmux vim)

# check the existence of required softwares
for cmd in "${requirements[@]}"; do
    if ! hash "$cmd" 2>/dev/null; then
        message "pre" "Please install $cmd before using this script" "error"
        exit 1
    fi
done

# vim
install-vim() {
    dotfile "vim" "vimrc"
}

# configurations on different tools
# which are installed by ./start.sh env
install-conf() {
    dotfile "conf" "dircolors"

    configfile "aria2" "" "conf"
    configfile "htop" "" "conf"

    configrootfile "curl" ".curlrc"
    dotfile "wget" "wgetrc"
}

# wakatime
install-wakatime() {
    mkdir "$HOME/.wakatime" &>/dev/null || true
    dotfile "wakatime" "wakatime.cfg"
}

# tmux
install-tmux() {
    configfile "tmux" "" "tmux"
    configfile "tmuxs" "" "tmux"
    configfile "tmuxp" "" "tmux"

    # main.yaml is this host's Main layout. The layouts of every host are in
    # hosts/, a folder tmuxp and Elabrava's ⌘T do not list, so only main shows.
    # A work laptop's layout is in the employer's own keys repository, which
    # links main.yaml to it with an absolute path; that link stays.
    local host="${HOSTNAME%%.*}"
    if [[ "$(readlink "$root/tmux/tmuxp/main.yaml")" == /* && -e "$root/tmux/tmuxp/main.yaml" ]]; then
        return 0
    elif [ -f "$root/tmux/tmuxp/hosts/$host.yaml" ]; then
        ln -sfn "hosts/$host.yaml" "$root/tmux/tmuxp/main.yaml"
    else
        ln -sfn "hosts/_default.yaml" "$root/tmux/tmuxp/main.yaml"
    fi
}

# bin
install-bin() {
    dotfile "bin" "bin" false
}

# general
install-general() {
    if [ "$SHELL" != '/bin/zsh' ]; then
        message "general" "please change your shell to zsh manually"
    fi
}

# calls each module's install function.
modules=(conf tmux wakatime vim bin general)
for module in "${modules[@]}"; do
    message "$module" "---"
    echo
    install-"$module"
    echo
    message "$module" "---"
    echo
done
