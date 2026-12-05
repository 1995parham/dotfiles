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
# not access: the badge looks for a utun route that covers GitLab's address,
# and then probes GitLab itself. A red badge means: start vpn-baly.
#
# "IQ", not the flag emoji: see tunnel-badge.sh for why a two-codepoint flag
# makes the bottom status line wrap.
set -u

probe_host=${BALY_VPN_PROBE:-10.40.5.169}
probe_port=${BALY_VPN_PROBE_PORT:-443}

# A route counts only if it is /8 or narrower: a full-tunnel VPN (wg-quick
# with 0/1 and 128/1) also sends the probe to a utun. route(8) cannot tell the
# two apart, because after the first packet it answers with a cloned host
# route that has no mask. netstat prints a prefix without its trailing zero
# octets ("10.40/15"), and leaves out the length when it is 8 per octet.
netstat -rnf inet 2>/dev/null | awk -v ip="$probe_host" '
    function addr(s, o, n, i, v) {
        n = split(s, o, ".")
        for (i = 1; i <= 4; i++) v = v * 256 + (i <= n ? o[i] : 0)
        return v
    }
    BEGIN { p = addr(ip) }
    $1 ~ /^[0-9]/ && $3 !~ /H/ && $4 ~ /^utun/ {
        len = split($1, d, "/") == 2 ? d[2] : 8 * split(d[1], o, ".")
        size = 2 ^ (32 - len)
        if (len >= 8 && int(p / size) == int(addr(d[1]) / size)) found = 1
    }
    END { exit !found }' || exit 0

pill() {
    printf '#[fg=%s]\xee\x82\xb6#[fg=colour235 bg=%s bold] 🚕 IQ #[fg=%s bg=default nobold]\xee\x82\xb4 \n' "$1" "$1" "$1"
}

if nc -z -G 2 -w 2 "$probe_host" "$probe_port" >/dev/null 2>&1; then
    pill '#d2fc9e'
else
    pill '#ff5c7a'
fi
