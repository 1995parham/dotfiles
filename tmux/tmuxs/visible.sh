#!/usr/bin/env bash
# Waits until this pane is on a terminal's screen: its session has a client
# and its window is the current one. tmuxp loads a layout with no client
# attached, and tmux passes an image (allow-passthrough on) only to a terminal
# that shows the pane, so a layout's logo is drawn after this:
#   ~/.config/tmuxs/visible.sh && chafa logo.png
set -euo pipefail

pane="${TMUX_PANE:?visible.sh runs in a tmux pane}"
until [[ "$(tmux display-message -p -t "$pane" '#{&&:#{session_attached},#{window_active}}')" == 1 ]]; do
    sleep 0.5
done
