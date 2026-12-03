#!/usr/bin/env bash

root=${root:?"root must be set"}

usage() {
    echo "Elabrava is Parham's own terminal: Persian (right-to-left) text on Ghostty's engine: https://github.com/1995parham/elabrava"

    # shellcheck disable=1004,2016
    echo '
      _       _
  ___| | __ _| |__  _ __ __ ___   ____ _
 / _ \ |/ _` | |_ \| |__/ _` \ \ / / _` |
|  __/ | (_| | |_) | | | (_| |\ V / (_| |
 \___|_|\__,_|_.__/|_|  \__,_| \_/ \__,_|
  '
}

# macOS 26 on Apple silicon only, for now: the Linux app (1995parham/elabrava-linux) does not exist yet.
main_brew() {
    if [[ "$(uname)" == "Darwin" ]]; then
        require_brew_cask 1995parham/tap/elabrava
    fi
}

main() {
    # config.toml; Elabrava only reads it, so the whole folder is linked.
    configfile elabrava

    local elabrava_bin=/Applications/Elabrava.app/Contents/MacOS/Elabrava
    if [[ ! -x "${elabrava_bin}" ]]; then
        msg 'Elabrava.app not found in /Applications, nothing more to do' 'notice'
        return 0
    fi

    # A setting the new version does not take, or a new one this file lacks, shows here.
    if diff -q <("${elabrava_bin}" --print-config | grep -E '^[a-z_]+ =' | cut -d= -f1 | sort) \
        <(grep -E '^[a-z_]+ =' "${root}/elabrava/config.toml" | cut -d= -f1 | sort) >/dev/null; then
        msg 'config.toml has every setting of this version' 'success'
    else
        msg "config.toml and this version have different settings, compare with: ${elabrava_bin} --print-config" 'warn'
    fi
}

main_parham() {
    return 0
}
