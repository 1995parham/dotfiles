#!/usr/bin/env bash
# Shows a tmux session. In Elabrava with [tmux] tabs each session has a tab of
# its own, so this shows that tab (and opens one when there is none) instead of
# moving this tab's client to another session; elsewhere the client switches.
#
# The argument is a target as choose-tree and switch-mode give it ("=Main:" for
# a session, "=Main:1." for a window) or a session's name.
set -euo pipefail

target="${1:?usage: switch.sh <target or session>}"
[[ "$target" == *:* ]] || target="=${target}:"
session="${target#=}"
session="${session%%:*}"

elabrava_ctl=/Applications/Elabrava.app/Contents/MacOS/Elabrava
if [[ -z "${ELABRAVA_SOCKET:-}" ]]; then
    eval "$(tmux show-environment -s ELABRAVA_SOCKET 2>/dev/null || true)"
fi

if [[ -n "${ELABRAVA_SOCKET:-}" && -x "$elabrava_ctl" ]] &&
    "$elabrava_ctl" ctl session "name=${session}" >/dev/null 2>&1; then
    # a window chosen in the tree becomes its session's current window
    if [[ "$target" == *:?* ]]; then
        tmux select-window -t "${target%.}"
    fi
else
    # -Z keeps a zoomed pane zoomed, as tmux's own switchers do
    tmux switch-client -Z -t "$target"
fi
