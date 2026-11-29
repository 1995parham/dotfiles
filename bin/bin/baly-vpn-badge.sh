#!/usr/bin/env bash
# tmux status badge for Baly (Iraq): can this Mac reach Baly's GitLab?
#
#   🚕 IQ 🟢   a tunnel routes Baly and gitlab.baly.services answers
#   🚕 IQ 🔴   a tunnel routes Baly, but GitLab does not answer
#   (nothing)  no tunnel routes Baly
#
# Two VPNs route Baly's 10.40.0.0/16: the Baly OpenVPN (vpn-baly, a 10.40/16
# route) and the Snapp Cisco VPN (snapp-vpn, a 10.40/15 route). The Snapp VPN
# keeps its route even when Snapp stops carrying Baly traffic, so a route is
# not access: the badge asks the routing table which interface takes GitLab's
# address, and then probes GitLab itself. A red badge means: start vpn-baly.
#
# "IQ", not the flag emoji: see tunnel-badge.sh for why a two-codepoint flag
# makes the bottom status line wrap.
set -u

probe_host=${BALY_VPN_PROBE:-10.40.5.169}
probe_port=${BALY_VPN_PROBE_PORT:-443}

iface=$(route -n get "$probe_host" 2>/dev/null | awk '$1 == "interface:" {print $2}')
[[ "$iface" == utun* ]] || exit 0

if nc -z -G 2 -w 2 "$probe_host" "$probe_port" >/dev/null 2>&1; then
    printf '🚕 IQ 🟢 \n'
else
    printf '🚕 IQ 🔴 \n'
fi
