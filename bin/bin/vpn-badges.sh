#!/usr/bin/env bash
# tmux status badges of the VPNs that live outside this repository. An
# employer's own keys repository links a script to ~/.config/vpn.d, and
# `<script> badge` prints its pill, or nothing when no tunnel is up. The same
# script gives the VPN popup its entry (tmuxs/vpn.sh).
set -u

for script in "${XDG_CONFIG_HOME:-$HOME/.config}"/vpn.d/*.sh; do
    [[ -x "$script" ]] && "$script" badge 2>/dev/null | tr -d '\n'
done
echo
