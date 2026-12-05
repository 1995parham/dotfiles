#!/usr/bin/env bash
# tmux status badge for Baly (Iraq): can this Mac reach Baly's GitLab?
#
#   green pill "🚕 IQ"  a tunnel routes Baly and gitlab.baly.services answers
#   red pill "🚕 IQ"    a tunnel routes Baly, but GitLab does not answer
#   (nothing)           no tunnel routes Baly
#
# The pill is the shape status-bar.conf gives the session and the hostname: the
# Nerd Font half circles U+E0B6 and U+E0B4 around a block in the palette's
# green (#d2fc9e) or the bell's red (#ff5c7a). tmux reads the #[...] styles in
# the output of #(...).
#
# Two VPNs route Baly's 10.40.0.0/16: the Baly OpenVPN (vpn-baly, a 10.40/16
# route) and the Snapp Cisco VPN (snapp-vpn, a 10.40/15 route). The Snapp VPN
# keeps its route even when Snapp stops carrying Baly traffic, so a route is
# not access: the badge asks the routing table which route takes GitLab's
# address, and then probes GitLab itself. A red badge means: start vpn-baly.
#
# "IQ", not the flag emoji: see tunnel-badge.sh for why a two-codepoint flag
# makes the bottom status line wrap.
set -u

probe_host=${BALY_VPN_PROBE:-10.40.5.169}
probe_port=${BALY_VPN_PROBE_PORT:-443}

read -r iface mask < <(route -n get "$probe_host" 2>/dev/null |
    awk '$1 == "interface:" {i = $2} $1 == "mask:" {m = $2} END {print i, m}')
[[ "$iface" == utun* ]] || exit 0
# A full-tunnel VPN (wg-quick with 0/1 and 128/1) also sends the probe to a
# utun. Only a route of /8 or narrower is a route to Baly.
[[ "$mask" == 255.* ]] || exit 0

pill() {
    printf '#[fg=%s]\xee\x82\xb6#[fg=colour235 bg=%s bold] 🚕 IQ #[fg=%s bg=default nobold]\xee\x82\xb4 \n' "$1" "$1" "$1"
}

if nc -z -G 2 -w 2 "$probe_host" "$probe_port" >/dev/null 2>&1; then
    pill '#d2fc9e'
else
    pill '#ff5c7a'
fi
