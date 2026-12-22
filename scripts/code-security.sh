#!/usr/bin/env bash

usage() {
    echo -n "find secrets and unsafe github workflows before they are pushed"
    # shellcheck disable=1004,2016
    echo '
               _                                      _ _
  ___ ___   __| | ___   ___  ___  ___ _   _ _ __(_) |_ _   _
 / __/ _ \ / _` |/ _ \ / __|/ _ \/ __| | | | |__| | __| | | |
| (_| (_) | (_| |  __/ \__ \  __/ (__| |_| | |  | | |_| |_| |
 \___\___/ \__,_|\___| |___/\___|\___|\__,_|_|  |_|\__|\__, |
                                                       |___/
  '
}

#   gitleaks:   secrets in the files and in the git history
#   zizmor:     unsafe github actions workflows (injection, wide permissions, unpinned actions)
#   actionlint: github actions workflows that are wrong

main_brew() {
    require_brew gitleaks zizmor actionlint
}

main_pacman() {
    require_pacman gitleaks zizmor actionlint
}

main() {
    msg "gitleaks $(gitleaks version), $(zizmor --version), actionlint $(actionlint --version | head -1)"
}
