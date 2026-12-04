#!/usr/bin/env bash
set -e

# The hosts of ~/.ssh/config and the files it includes, one for each Host line:
# its first name that is not a pattern, as Elabrava's ⌘T lists them. A line
# such as "Host death-star.home.1995parham.me 192.168.78.4" is one host.
ssh_hosts() {
    local configs=("$HOME/.ssh/config") pattern
    while read -r _ pattern; do
        pattern="${pattern/#\~/$HOME}"
        [[ "$pattern" == /* ]] || pattern="$HOME/.ssh/$pattern"
        # shellcheck disable=2206
        configs+=($pattern)
    done < <(grep -i '^[[:space:]]*include[[:space:]]' "$HOME/.ssh/config" 2>/dev/null)

    cat "${configs[@]}" 2>/dev/null |
        awk 'tolower($1) == "host" { for (i = 2; i <= NF; i++) if ($i !~ /[*?!]/) { if (!seen[$i]++) print $i; break } }'
}

host=$(ssh_hosts | fzf --color=fg:#ffa500,hl:#a9a9a9,prompt:#adff2f,separator:#ffe983,info:#ffe2ec)

# Elabrava shows the host's tab, or opens one with ssh and tmux on the host,
# as its ⌘T does ([tmux] tabs). Without the tmux tabs it opens a tab with ssh
# through its control socket; the tab runs the line with $SHELL -c.
elabrava_ctl=/Applications/Elabrava.app/Contents/MacOS/Elabrava

# Ghostty has no CLI for opening a tab; on macOS it is scripted with
# AppleScript. Opens a tab in the front window, types the command into its
# shell and titles the tab.
ghostty_new_tab() {
    osascript - "$1" "$2" <<'APPLESCRIPT'
on run argv
    tell application "Ghostty"
        set cfg to new surface configuration
        set initial input of cfg to (item 1 of argv) & linefeed
        if (count of windows) is 0 then
            set w to new window with configuration cfg
            set t to selected tab of w
        else
            set t to new tab in front window with configuration cfg
        end if
        set name override of t to item 2 of argv
    end tell
end run
APPLESCRIPT
}

if [[ "$OSTYPE" == "darwin"* ]]; then
    # tmux can be shared between terminal emulators, so ask it which one the
    # current client runs in instead of checking what is installed.
    eval "$(tmux show-environment -s "ELABRAVA_SOCKET" 2>/dev/null || true)"
    eval "$(tmux show-environment -s "GHOSTTY_RESOURCES_DIR" 2>/dev/null || true)"

    if [[ -n "${ELABRAVA_SOCKET:+set}" ]] && [[ -x "${elabrava_ctl}" ]]; then
        "${elabrava_ctl}" ctl session "host=${host}" >/dev/null ||
            "${elabrava_ctl}" ctl open "command=ssh $(printf '%q' "$host")" >/dev/null
    elif [[ -n "${GHOSTTY_RESOURCES_DIR:+set}" ]]; then
        ghostty_new_tab "ssh $host" "ssh @ $host"
    fi
else
    # . character has special meaning for tmux, it uses
    # that for separating window from pane.
    name="-|-$(basename "$host" | tr '.' '_')"
    current_session="$(tmux display-message -p '#S')"

    sessions=$(tmux list-sessions | sed 's/: .*$//')

    current_session=$(
        printf "%s\n[new]" "$sessions" |
            fzf \
                --color=fg:#ffa500,hl:#a9a9a9,prompt:#adff2f,separator:#ffe983,info:#ffe2ec \
                --query "$current_session" \
                --preview="tmux capture-pane -ep -t {}"
    )

    if [ "$current_session" == "[new]" ]; then
        read -r -p "please enter the new session name: " new_session
        if [ -n "$new_session" ]; then
            tmux new-session -s "$new_session" -d -n 'scratch' -c "$HOME/Downloads"
            current_session="$new_session"
        else
            exit 0
        fi
    fi

    tmux kill-window -t "$current_session:=$name" &>/dev/null || true
    tmux new-window -t "$current_session" -c "$HOME/Downloads" -n "$name" "ssh $host"
    tmux split-window -t "$current_session:=$name" -c "$HOME/Downloads" "ssh $host"
    tmux select-pane -t "$current_session:=$name.0"
fi
