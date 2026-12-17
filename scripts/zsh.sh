#!/usr/bin/env bash
usage() {
    echo "The Z shell is a Unix shell that can be used as an interactive login shell and as a command interpreter for shell scripting."

    # shellcheck disable=1004,2016
    echo '
         _
 _______| |__
|_  / __| |_ \
 / /\__ \ | | |
/___|___/_| |_|
  '
}

root=${root:?"root must be set"}

main_pacman() {
    require_pacman zsh
}

main_xbps() {
    require_xbps zsh
}

main_pkg() {
    require_pkg zsh
}

main_apt() {
    require_apt zsh
}

main_brew() {
    require_brew zsh zsh-completions

    local brew_prefix
    brew_prefix="$(brew --prefix)"

    msg 'setting permissions on zsh completion directories'
    if ! chmod go-w "$brew_prefix/share" 2>/dev/null; then
        msg 'failed to set permissions on brew share directory (this may be normal)' 'warning'
    fi

    if ! chmod -R go-w "$brew_prefix/share/zsh" 2>/dev/null; then
        msg 'failed to set permissions on zsh completions directory (this may be normal)' 'warning'
    fi

    rm -f "$HOME/.zcompdump"
}

main() {
    # ~/.zshrc and ~/.zprofile are links to the shared files, so a program
    # that adds lines to them changes the repository, where git shows it.
    zsh_adopt zshrc
    zsh_adopt zprofile
    dotfile "zsh" "zshrc.shared"
    dotfile "zsh" "zshenv"
    dotfile "zsh" "zsh.plug"
}

# zsh_adopt <name>: move a plain ~/.<name> aside once, then link zsh/<name>.
# the old file keeps what installers wrote; a line this machine still needs
# goes to hosts/<host>/zsh/<name>.
zsh_adopt() {
    local name=$1
    local file="$HOME/.${name}"

    if [ -f "${file}" ] && [ ! -L "${file}" ]; then
        local backup
        backup="${file}.before-dotfiles.$(date +%Y%m%d%H%M%S)"
        if ! mv "${file}" "${backup}"; then
            msg "failed to move ${file} aside" 'error'
            return 1
        fi
        msg "moved ${file} to ${backup}: move what this machine still needs to hosts/$(_host_short)/zsh/${name}" 'warning'
    fi

    dotfile "zsh" "${name}"
}
