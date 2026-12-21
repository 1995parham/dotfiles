#!/usr/bin/env bash

usage() {
    echo -n -e "private messenger with end-to-end encryption, the desktop app links to the phone"

    # shellcheck disable=1004,2016
    echo '
     _                   _
 ___(_) __ _ _ __   __ _| |
/ __| |/ _` | |_ \ / _` | |
\__ \ | (_| | | | | (_| | |
|___/_|\__, |_| |_|\__,_|_|
       |___/
  '
}

main_pacman() {
    require_pacman signal-desktop
}

main_xbps() {
    require_xbps Signal-Desktop
}

main_apt() {
    # signal ships its own apt repository, for amd64 only:
    # https://signal.org/download/linux/
    if [[ "$(dpkg --print-architecture)" != "amd64" ]]; then
        msg 'signal desktop has packages for amd64 only' 'error'
        return 1
    fi

    if ! require_apt_repo signal-desktop "https://updates.signal.org/desktop/apt/keys.asc" \
        "https://updates.signal.org/desktop/apt" xenial; then
        msg 'failed to add the signal repository' 'error'
        return 1
    fi

    require_apt signal-desktop
}

main_brew() {
    require_brew_cask signal
}

main() {
    msg 'open signal and scan its qr code from the phone: Settings > Linked devices' 'notice'
}
