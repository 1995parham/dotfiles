#!/usr/bin/env bash

usage() {
    echo "Bash is a Unix shell and command language written by Brian Fox for the GNU Project as a free software replacement for the Bourne shell."

    # shellcheck disable=1004,2016
    echo '
 _               _
| |__   __ _ ___| |__
| |_ \ / _` / __| |_ \
| |_) | (_| \__ \ | | |
|_.__/ \__,_|___/_| |_|
  '
}

root=${root:?"root must be set"}

main_pacman() {
    require_pacman bash bash-completion
}

main_pkg() {
    require_pkg bash bash-completion
}

main_xbps() {
    require_xbps bash bash-completion
}

main_apt() {
    require_apt bash
}

main_brew() {
    # bash-completion@2 is loaded lazily (on first <Tab>) from bashrc.shared's
    # darwin block, so we only need the package here — do NOT append an eager
    # `source .../bash_completion.sh` to .bashrc; that re-adds ~0.6s of startup
    # by sourcing the whole compat dir on every launch.
    require_brew bash bash-completion@2
}

main() {
    # ~/.bashrc and ~/.bash_profile are links to the shared files, so a
    # program that adds lines to them changes the repository, where git shows it.
    bash_adopt bashrc
    bash_adopt bash_profile
    dotfile "bash" "bashrc.shared"
}

# bash_adopt <name>: move a plain ~/.<name> aside once, then link bash/<name>.
# the old file keeps what installers wrote; a line this machine still needs
# goes to hosts/<host>/bash/bashrc.
bash_adopt() {
    local name=$1
    local file="$HOME/.${name}"

    if [ -f "${file}" ] && [ ! -L "${file}" ]; then
        local backup
        backup="${file}.before-dotfiles.$(date +%Y%m%d%H%M%S)"
        if ! mv "${file}" "${backup}"; then
            msg "failed to move ${file} aside" 'error'
            return 1
        fi
        msg "moved ${file} to ${backup}: move what this machine still needs to hosts/$(_host_short)/bash/bashrc" 'warning'
    fi

    dotfile "bash" "${name}"
}
