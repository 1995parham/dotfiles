#!/usr/bin/env bash
# Shows a tmux session. In Elabrava with [tmux] tabs each session has a tab of
# its own, so this shows that tab (and opens one when there is none) instead of
# moving this tab's client to another session; elsewhere the client switches.
#
# The argument is a target as choose-tree gives it ("=Main:" for a session,
# "=Main:1." for a window) or a session's name; without one, fzf asks.
set -euo pipefail

target="${1:-}"
if [[ -z "$target" ]]; then
    target="$(tmux list-sessions -F '#{session_name}' |
        fzf --reverse --color=fg:#ffa500,hl:#a9a9a9,prompt:#adff2f,separator:#ffe983,info:#ffe2ec)" || exit 0
fi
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
    tmux switch-client -t "$target"
fi
