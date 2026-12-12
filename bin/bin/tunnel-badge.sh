#!/usr/bin/env bash
# tmux status badge for the active home tunnel -- WireGuard OR sing-box -- with
# LIVE reachability checks, so the badge reflects a tunnel that works rather
# than one that merely left a marker file behind.
#
#   sing-box 🏠 🟢  IR 🟢  🌍 🟢
#     name  the tunnel actually carrying the house right now
#     🏠    the home LAN answers through the tunnel
#     IR    an Iranian site answers (through the tunnel)
#     🌍    a foreign site answers   (local uplink / Speedify)
#   🟢 = answered within the timeout, 🔴 = did not.
#
# Replaces the older wg-badge.sh, which detected wg-quick only and so printed
# NOTHING once the house moved to sing-box -- a silent blank where the whole
# point is at-a-glance state.
#
# The home probe is HTTP, not ping, and that matters: sing-box's gvisor TUN
# answers ICMP for routed addresses itself, so a ping to the home LAN succeeds
# in ~0.4 ms whether or not the tunnel can actually carry anything. It is a
# green light wired to nothing.
#
# All probes run in parallel, bounded to ~3 s, and bypass the shell proxy
# variables: with all_proxy set, curl reports the PROXY's connectivity instead
# of ours -- a confident wrong answer.
set -u

# --- which tunnel is up ----------------------------------------------------
#
# The pattern is anchored to the start of the command line. pgrep -f matches the
# whole command line of every process, so an unanchored pattern also matched any
# shell command that merely CONTAINED the text (an ssh that starts sing-box on
# another host, an agent's command) and the badge came and went with it.
#
# Since 2026-12-12 the tunnel is the always-on launchd daemon
# com.1995parham.sing-box-home (sb-profile.sh in the keys repo), which runs a
# copy of tun.json as sing-box-home/config.json. A loaded daemon counts even
# while launchd restarts sing-box, so the badge then shows red lights rather
# than nothing.
name=""
if launchctl print system/com.1995parham.sing-box-home >/dev/null 2>&1 ||
    pgrep -f "^([^ ]*/)?sing-box run -c .*(tun|sing-box-home/config)\.json" >/dev/null 2>&1; then
    name="sing-box"
else
    for f in /var/run/wireguard/*.name; do
        [[ -e $f ]] || continue
        n="${f##*/}"
        name="wg-${n%.name}"
        break
    done
fi
# Nothing up: print nothing, exactly as the old badge did, so the status line
# collapses instead of showing a row of red for a tunnel nobody asked for.
[[ -n "$name" ]] || exit 0

probe() {
    env -u all_proxy -u http_proxy -u https_proxy -u ALL_PROXY -u HTTP_PROXY -u HTTPS_PROXY \
        curl -sS -k -o /dev/null --connect-timeout 2 --max-time 3 "$1" >/dev/null 2>&1
}

probe https://192.168.78.50/ &
p_home=$!
probe https://www.digikala.com/ &
p_iran=$!
probe https://1.1.1.1/ &
p_world=$!

# wait in the main shell: inside $(...) the jobs would not be our children
if wait "$p_home"; then home="🟢"; else home="🔴"; fi
if wait "$p_iran"; then iran="🟢"; else iran="🔴"; fi
if wait "$p_world"; then world="🟢"; else world="🔴"; fi

# "IR", not the flag emoji. A flag is two regional-indicator codepoints, which
# tmux counts as one two-cell character; a terminal that does not join the pair
# draws two separate symbols, in up to four cells. This badge is right-aligned
# on the bottom line of the screen, so two extra cells run past the last column
# of the last row, the terminal wraps, and the whole screen scrolls up a line
# on every status redraw. The other symbols are single codepoints that every
# terminal draws two cells wide.
printf '%s 🏠 %s  IR %s  🌍 %s \n' "$name" "$home" "$iran" "$world"
