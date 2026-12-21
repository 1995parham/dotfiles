#!/usr/bin/env bash
set -euo pipefail

# The popup inherits the tmux server's environment, and a server started over
# SSH with a bare `tmux new-session` has no linuxbrew on PATH: fzf, tmuxp, fd
# and bat are then not found and the picker closes without a word. Look for
# brew in its default prefix, or in the home folder for a machine without sudo.
if [[ "$OSTYPE" != "darwin"* ]] && [ -z "${HOMEBREW_PREFIX:-}" ]; then
    for _brew in /home/linuxbrew/.linuxbrew/bin/brew "$HOME/.linuxbrew/bin/brew"; do
        if [ -x "$_brew" ]; then
            eval "$("$_brew" shellenv)"
            break
        fi
    done
    unset _brew
fi

for tool in fzf tmuxp; do
    if ! command -v "$tool" >/dev/null; then
        echo "$tool not found on PATH ($PATH)" >&2
        read -rsn1 -p "Press any key to close" || true
        exit 1
    fi
done

config_dir="$HOME/.config/tmuxp"

# Find all yaml files; hosts/ holds each host's Main layout, which main.yaml
# links to, so only the top level is listed (as tmuxp and Elabrava do)
mapfile -t yaml_files < <(fd -e yaml --max-depth 1 . "$config_dir" 2>/dev/null || find "$config_dir" -maxdepth 1 -name "*.yaml" 2>/dev/null)

if [ ${#yaml_files[@]} -eq 0 ]; then
    echo "No tmuxp config files found in $config_dir" >&2
    exit 1
fi

# Select layout using fzf
layout=$(
    # shellcheck disable=2016
    grep -h 'session_name:' "${yaml_files[@]}" 2>/dev/null | cut -d':' -f2 | awk '{$1=$1;print}' | sort -u |
        fzf --color=fg:#ffa500,hl:#a9a9a9,prompt:#adff2f,separator:#ffe983,info:#ffe2ec \
            --preview='bat -f $(grep -l {} '"${yaml_files[*]}"' 2>/dev/null | head -1)' || true
)

if [ -z "$layout" ]; then
    exit 1
fi

# Find the config file for the selected layout
path=""
for file in "${yaml_files[@]}"; do
    if grep -q "^session_name: $layout\$" "$file" 2>/dev/null; then
        path="$file"
        break
    fi
done

if [ -z "$path" ] || [ ! -f "$path" ]; then
    echo "Config file not found for layout: $layout" >&2
    exit 1
fi

# Detect current terminal emulator
detect_terminal() {
    eval "$(tmux show-environment -s "ELABRAVA_SOCKET")"
    if [[ -n "${ELABRAVA_SOCKET:+set}" ]]; then
        echo "elabrava"
        return
    fi

    eval "$(tmux show-environment -s "GHOSTTY_RESOURCES_DIR")"
    if [[ -n "${GHOSTTY_RESOURCES_DIR:+set}" ]]; then
        echo "ghostty"
        return
    fi

    echo "unknown"
}

# Ghostty has no CLI for opening a tab; on macOS it is scripted with
# AppleScript. Opens a tab in the front window that runs the given command
# line and closes when it exits.
ghostty_new_tab() {
    osascript - "$1" <<'APPLESCRIPT'
on run argv
    tell application "Ghostty"
        set cfg to new surface configuration
        set command of cfg to item 1 of argv
        if (count of windows) is 0 then
            new window with configuration cfg
        else
            new tab in front window with configuration cfg
        end if
    end tell
end run
APPLESCRIPT
}

# using commands are better because tmux can be shared between different
# terminal emulators and this will mess up the environment variables.
# tmuxp loads the layout only when its session does not run, then the tab
# attaches either way (as Elabrava's ⌘T does).
cmd="$(printf 'tmux has-session -t %q 2>/dev/null || tmuxp load -y -d %q; exec tmux new-session -A -s %q' "=$layout" "$path" "$layout")"

if [[ "${OSTYPE}" == "darwin"* ]]; then
    bash_path="$(command -v bash)"
    current_terminal=$(detect_terminal)

    elabrava_ctl=/Applications/Elabrava.app/Contents/MacOS/Elabrava
    if [[ "$current_terminal" == "elabrava" ]] && [[ -x "$elabrava_ctl" ]]; then
        # Elabrava shows the session's tab, or opens one that loads the layout
        # ([tmux] tabs); without the tmux tabs, a tab that runs the line with
        # $SHELL -c
        "$elabrava_ctl" ctl session "layout=$(basename "$path" .yaml)" >/dev/null ||
            "$elabrava_ctl" ctl open "command=$(printf '%q -ilc %q' "$bash_path" "$cmd")" >/dev/null
    elif [[ "$current_terminal" == "ghostty" ]]; then
        ghostty_new_tab "$(printf '%q -ilc %q' "$bash_path" "$cmd")"
    else
        # Fallback: run directly if no supported terminal emulator detected
        tmuxp load "$path" -y
    fi
else
    tmuxp load "$path" -y
fi
