#!/usr/bin/env bash

usage() {
    echo "the Barcelona wallpapers on macOS, which noctalia rotates on hyprland"
    echo
    echo "fetches ~/Pictures/Barcelona (wallpapers/barcelona.sh) once, then opens"
    echo "the Wallpaper settings: choose that folder there and macOS rotates it."

    cat <<'EOF'

               _ _
__      ____ _| | |_ __   __ _ _ __   ___ _ __
\ \ /\ / / _` | | | '_ \ / _` | '_ \ / _ \ '__|
 \ V  V / (_| | | | |_) | (_| | |_) |  __/ |
  \_/\_/ \__,_|_|_| .__/ \__,_| .__/ \___|_|
                  |_|         |_|
EOF
}

root=${root:?"root must be set"}

wallpaper_dir="$HOME/Pictures/Barcelona"

main_brew() {
    # ~50 MB of Commons renditions, so they are fetched rather than kept here.
    # Run wallpapers/barcelona.sh by hand to be asked for more of them.
    if [[ ! -f "$wallpaper_dir/lock.jpg" ]]; then
        action "wallpaper" "fetching the Barcelona wallpapers into $wallpaper_dir"
        bash "${root}/wallpapers/barcelona.sh" --no-ask "$wallpaper_dir"
    fi

    # macOS has no supported way to set a rotating folder from a script, and
    # pictures set one by one from a script piled up in "Your Photos" of the
    # Wallpaper settings, so the folder is chosen there once.
    action "wallpaper" "opening the Wallpaper settings"
    open "x-apple.systempreferences:com.apple.Wallpaper-Settings.extension"

    msg "choose $wallpaper_dir with 'Add Folder or Album…', then turn on its rotation" "notice"
}
