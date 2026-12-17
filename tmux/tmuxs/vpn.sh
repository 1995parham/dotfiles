#!/usr/bin/env bash
# Connect or disconnect a VPN from a tmux popup (prefix + u).
#
# It lists each VPN this machine has with its state, and the action that
# changes it: the house split (the always-on sing-box daemon of the keys repo,
# Iranian addresses through the house), the Snapp DC VPN (Cisco Secure Client)
# and the Baly VPN (OpenVPN with Google SSO). The action runs here in the
# popup, because each one can ask for something: sudo for the house split and
# Baly, gopass for Snapp, a browser login for Baly. The status line shows the
# result (tunnel-badge.sh, snapp-vpn-badge.sh, baly-vpn-badge.sh).
#
# snapp-vpn and baly-vpn are shell functions from the keys repo
# (bash/aliases), so they run in an interactive zsh, which loads them.
set -u

keys="${KEYS_ROOT:-$HOME/Documents/Git/parham/1995parham/keys}"
sb_profile="$keys/vpn/home/sing-box/sb-profile.sh"
cisco=/opt/cisco/secureclient/bin/vpn
baly_config="$keys/vpn/baly/baly.ovpn"

entries=()

# The house split is a launchd daemon, so it exists only on macOS.
if [[ -r "$sb_profile" ]] && command -v launchctl >/dev/null 2>&1; then
    if launchctl print system/com.1995parham.sing-box-home >/dev/null 2>&1; then
        entries+=("house split   up     → disconnect	bash '$sb_profile' down")
    else
        entries+=("house split   down   → connect	bash '$sb_profile' up")
    fi
fi

if [[ -x "$cisco" ]]; then
    if "$cisco" state 2>/dev/null | grep -q 'state: Connected'; then
        entries+=("snapp         up     → disconnect	zsh -ic 'snapp-vpn disconnect'")
    else
        entries+=("snapp         down   → connect	zsh -ic 'snapp-vpn connect'")
    fi
fi

if [[ -r "$baly_config" ]] && command -v openvpn >/dev/null 2>&1; then
    if pgrep -f "openvpn --config .*baly\.ovpn" >/dev/null 2>&1; then
        entries+=("baly          up     → disconnect	zsh -ic 'baly-vpn disconnect'")
    else
        entries+=("baly          down   → connect	zsh -ic 'baly-vpn connect'")
    fi
fi

if ((${#entries[@]} == 0)); then
    echo "no VPN is set up on this machine"
    read -r -n 1 -s
    exit 0
fi

choice=$(printf '%s\n' "${entries[@]}" |
    fzf --delimiter='\t' --with-nth=1 --no-sort --header='VPN          state' \
        --color=fg:#ffa500,hl:#a9a9a9,prompt:#adff2f,separator:#ffe983,info:#ffe2ec) || exit 0

command="${choice#*	}"
echo "==> ${choice%%	*}"
eval "$command"

# Keep the popup open, so the result can be read before it closes.
echo
read -r -n 1 -s -p "press a key to close"
tmux refresh-client -S
