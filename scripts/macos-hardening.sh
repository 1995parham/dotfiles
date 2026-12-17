#!/usr/bin/env bash
usage() {
    echo "harden macOS: Gatekeeper, the firewall, security updates and the Objective-See tools that watch for persistence and outbound connections"

    # shellcheck disable=1004,2016
    echo '
                                     _                   _            _
 _ __ ___   __ _  ___ ___  ___      | |__   __ _ _ __ __| | ___ _ __ (_)_ __
| |_ ` _ \ / _` |/ __/ _ \/ __|_____| |_ \ / _` | |__/ _` |/ _ \ |_ \| | |_ \
| | | | | | (_| | (_| (_) \__ \_____| | | | (_| | | | (_| |  __/ | | | | | | |
|_| |_| |_|\__,_|\___\___/|___/     |_| |_|\__,_|_|  \__,_|\___|_| |_|_|_| |_|


  __ _
 / _` |
| (_| |
 \__, |
 |___/
    '
}

root=${root:?"root must be set"}

# the application firewall; it has no man page, `socketfilterfw -h` lists its options
socketfilterfw=/usr/libexec/ApplicationFirewall/socketfilterfw

main_pacman() {
    return 1
}

main_xbps() {
    return 1
}

main_apt() {
    return 1
}

main_pkg() {
    return 1
}

main_brew() {
    section_header "Gatekeeper and quarantine" 60 "="

    # gatekeeper refuses an application that is not signed and notarized,
    # and the quarantine flag makes it check every downloaded file once.
    # this script owns both: macos.sh used to turn them off.
    msg 'turn on gatekeeper'
    sudo spctl --global-enable

    msg 'keep the quarantine flag on downloaded files'
    defaults write com.apple.LaunchServices LSQuarantine -bool true

    section_header "Firewall" 60 "="

    # a signed program may still listen, so sshd and the container engine keep
    # working; stealth mode stops the answers to ping and to closed ports.
    msg 'turn on the application firewall with stealth mode'
    sudo "${socketfilterfw}" --setglobalstate on
    sudo "${socketfilterfw}" --setstealthmode on
    sudo "${socketfilterfw}" --setallowsigned on
    sudo "${socketfilterfw}" --setallowsignedapp on

    section_header "Security updates" 60 "="

    # XProtect, its remediator and the other security data come as config data
    # and critical updates; installing them needs no restart. macOS upgrades
    # themselves stay manual, because they restart the machine.
    msg 'install security data and critical updates automatically'
    local key
    for key in AutomaticCheckEnabled AutomaticDownload ConfigDataInstall CriticalUpdateInstall; do
        sudo defaults write /Library/Preferences/com.apple.SoftwareUpdate "${key}" -bool true
    done

    section_header "Objective-See tools" 60 "="

    # LuLu asks before a new program connects out, BlockBlock alerts when
    # something installs itself to run at login or at boot, and KnockKnock
    # lists everything that already does.
    require_brew_cask lulu blockblock knockknock

    msg
    msg 'Approve LuLu as a network filter' 'notice'
    msg '  1. Open LuLu from /Applications and go through its first-run steps' 'info'
    msg '  2. Allow its system extension in System Settings > General > Login Items & Extensions' 'info'
    msg '  3. Allow the network filter when macOS asks for it' 'info'
    msg '  4. Keep "Allow Apple programs" and "Allow programs installed before" on, to avoid a storm of alerts' 'info'
    msg '  Quick command: open -a LuLu' 'info'
    yes_or_no "macos-hardening" 'Did you do it?'

    msg
    msg 'Give BlockBlock Full Disk Access' 'notice'
    msg '  1. Open BlockBlock from /Applications' 'info'
    msg '  2. Add BlockBlock in System Settings > Privacy & Security > Full Disk Access' 'info'
    msg '  3. Turn on "Run with no icon" if you do not want it in the menu bar' 'info'
    msg '  Quick command: open "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"' 'info'
    yes_or_no "macos-hardening" 'Did you do it?'

    msg
    msg 'Scan once with KnockKnock and look at every item it does not know' 'notice'
    msg '  1. Open KnockKnock and click "Scan"' 'info'
    msg '  2. Turn on the VirusTotal lookup in its preferences' 'info'
    msg '  3. Look at every launch agent, launch daemon and login item that is not signed by Apple' 'info'
    msg '  Quick command: open -a KnockKnock' 'info'
    yes_or_no "macos-hardening" 'Did you do it?'

    section_header "Homebrew taps" 60 "="

    # a tap is code from one GitHub repository that `brew upgrade` installs
    # without review; each one is a way in for a supply-chain attack.
    local tap taps=0
    while IFS= read -r tap; do
        [[ "${tap}" == homebrew/* ]] && continue
        list_item "${tap}" "warning" 1
        taps=$((taps + 1))
    done < <(brew tap)
    if [ "${taps}" -gt 0 ]; then
        msg "${taps} third-party taps: remove the ones you do not use (brew untap <name>)" 'warning'
    fi

    section_header "Status" 60 "="

    macos_hardening_status
}

macos_hardening_status() {
    macos_hardening_check 'System Integrity Protection' csrutil status -- 'enabled'
    macos_hardening_check 'FileVault' fdesetup status -- 'FileVault is On'
    macos_hardening_check 'Gatekeeper' spctl --status -- 'assessments enabled'
    macos_hardening_check 'Firewall' "${socketfilterfw}" --getglobalstate -- 'enabled'
    macos_hardening_check 'Firewall stealth mode' "${socketfilterfw}" --getstealthmode -- 'mode is on'
    macos_hardening_check 'Guest account' sysadminctl -guestAccount status -- 'disabled'
}

# macos_hardening_check <name> <command...> -- <text the output must contain>
macos_hardening_check() {
    local name=$1
    shift
    local command=()
    while [ "$1" != '--' ]; do
        command+=("$1")
        shift
    done
    local want=$2

    if "${command[@]}" 2>&1 | grep -q -F "${want}"; then
        list_item "${name}" "success" 1
    else
        list_item "${name}" "error" 1
    fi
}
