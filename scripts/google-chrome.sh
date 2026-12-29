#!/usr/bin/env bash

usage() {
    echo "Google Chrome is a fast and secure web browser developed by Google, designed to be the modern platform for web applications and seamless Browse across your devices."

    # shellcheck disable=1004,2016
    echo '
                         _                 _
  __ _  ___   ___   __ _| | ___        ___| |__  _ __ ___  _ __ ___   ___
 / _` |/ _ \ / _ \ / _` | |/ _ \_____ / __| |_ \| |__/ _ \| |_ ` _ \ / _ \
| (_| | (_) | (_) | (_| | |  __/_____| (__| | | | | | (_) | | | | | |  __/
 \__, |\___/ \___/ \__, |_|\___|      \___|_| |_|_|  \___/|_| |_| |_|\___|
 |___/             |___/
  '
}

pre_main() {
    msg 'bookmarks are synced using https://floccus.org/' 'info'
}

main_brew() {
    require_brew_cask google-chrome
    require_brew defaultbrowser

    if yes_or_no 'google-chrome' 'make google chrome the default browser?'; then
        defaultbrowser chrome
    fi
}

main_pacman() {
    require_aur google-chrome-beta google-chrome

    if yes_or_no 'google-chrome' 'make google chrome the default browser?'; then
        msg 'set default browser using xdg-settings'
        bash xdg-settings set default-web-browser google-chrome.desktop
    fi
}

main_parham() {
    msg '(stable): personal profiles'
    msg ''
    msg 'Profile 1 (main): parham.alvani@gmail.com - Parham'
    msg 'Profile 2 (personal): 1995parham@gmail.com - Parham'
    msg 'Profile 3 (google voice): reesemayfield1@gmail.com - Parham'

    msg '(beta): working profiles'
    msg ''
    msg 'Profile (company): <company-email> - <first-name> (<company-name>)'
}
