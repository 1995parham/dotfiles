#!/usr/bin/env bash
usage() {
    echo "1Password is a password manager; this installs its desktop app and its command line tool, op."

    # shellcheck disable=1004,2016,2028
    echo '
                                                            _
  ___  _ __   ___ _ __   __ _ ___ _____      _____  _ __ __| |
 / _ \| |_ \ / _ \ |_ \ / _` / __/ __\ \ /\ / / _ \| |__/ _` |
| (_) | | | |  __/ |_) | (_| \__ \__ \\ V  V / (_) | | | (_| |
 \___/|_| |_|\___| .__/ \__,_|___/___/ \_/\_/ \___/|_|  \__,_|
                 |_|
    '
}

pre_main() {
    # op signs in through the desktop app, with Touch ID or the system's
    # authentication; the app has no command for this setting.
    msg "in 1Password, turn on Settings > Developer > Integrate with 1Password CLI, then run: op vault list" "notice"
}

main_pacman() {
    # the AUR package checks the download against 1Password's signing key,
    # which makepkg needs in the user's keyring first.
    curl -sS https://downloads.1password.com/linux/keys/1password.asc | gpg --import
    require_aur 1password 1password-cli
}

main_xbps() {
    return 1
}

main_apt() {
    # 1Password ships its own apt repository with a debsig policy:
    # https://support.1password.com/install-linux/
    msg "install 1Password from https://support.1password.com/install-linux/" "warn"
    return 1
}

main_pkg() {
    return 1
}

main_brew() {
    require_brew_cask 1password 1password-cli
}

main() {
    # op signs in through the desktop app, with Touch ID or the system's
    # authentication; the app has no command for this setting.
    msg "in 1Password, turn on Settings > Developer > Integrate with 1Password CLI, then run: op vault list" "notice"
}

main_parham() {
    return 0
}
