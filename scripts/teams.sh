#!/usr/bin/env bash
usage() {
    echo -n -e "Microsoft Teams, the chat and meeting client of Microsoft 365"
    echo -n -e " (teams-for-linux, the community client, on Linux)"

    # shellcheck disable=1004,2016
    echo '
 _
| |_ ___  __ _ _ __ ___  ___
| __/ _ \/ _` | |_ ` _ \/ __|
| ||  __/ (_| | | | | | \__ \
 \__\___|\__,_|_| |_| |_|___/
  '
}

# microsoft retired its own linux client in 2022, so linux gets teams-for-linux,
# an electron wrapper around the teams web app.
main_pacman() {
    require_aur teams-for-linux-bin
}

main_apt() {
    require_snap teams-for-linux
}

main_brew() {
    require_brew_cask microsoft-teams
}
