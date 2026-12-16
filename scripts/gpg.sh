#!/usr/bin/env bash
usage() {
    echo "The GNU Privacy Guard"

    # shellcheck disable=1004,2016
    echo '

  __ _ _ __   __ _
 / _` | |_ \ / _` |
| (_| | |_) | (_| |
 \__, | .__/ \__, |
 |___/|_|    |___/
  '
}

root=${root:?"root must be set"}

# keep a passphrase cached for 24h, so a long unattended job (e.g. a timed
# aws-vault run from an agent with no tty for pinentry, or the upkeep sweep
# at 05:00 utc that signs its commits) outlives one unlock in the day before.
# an existing line is rewritten, not kept: a conf from before this rule had
# 600 and 7200, and only appending when missing left those in place.
cache_ttl() {
    agent_option default-cache-ttl 86400
    agent_option max-cache-ttl 86400
}

# bin/pinentry-auto (linked to ~/bin) asks in the terminal over ssh or with
# nobody at the screen, and in a window otherwise.
pinentry_auto() {
    agent_option pinentry-program "$HOME/bin/pinentry-auto"
}

# set one gpg-agent.conf option, rewriting the line when the option is there.
agent_option() {
    local conf="$HOME/.gnupg/gpg-agent.conf" key="$1" value="$2"
    touch "$conf"
    if grep -q "^$key " "$conf"; then
        # -i.bak works with both BSD and GNU sed; | because values are paths.
        sed -i.bak "s|^$key .*|$key $value|" "$conf" && rm -f "$conf.bak"
    else
        printf "%s %s\n" "$key" "$value" >>"$conf"
    fi
}

main_pacman() {
    require_pacman gnupg rng-tools
    mkdir -p "$HOME/.gnupg"

    pinentry_auto
    cache_ttl
}

main_apt() {
    require_apt gnupg2 git rng-tools
}

main_brew() {
    require_brew pinentry-mac pinentry gpg

    # gpg itself creates ~/.gnupg lazily, so on a fresh mac the append below
    # fails to open the file and takes the whole run down under `set -e`.
    mkdir -p "$HOME/.gnupg"
    chmod 0700 "$HOME/.gnupg"

    pinentry_auto
    cache_ttl

    # pinentry-mac reads this GPG Suite domain for its keychain settings, but
    # brew's standalone build ships without GPG Suite, so the domain does not
    # exist and reading it errors with
    #   Error: Domain 'org.gpgtools.common' not found.
    # writing the preference creates the domain and settles the question.
    defaults write org.gpgtools.common DisableKeychain -bool YES

    # exits 1 when no agent is running, which is not a failure here.
    pkill gpg-agent || true
}

main() {
    return 0
}

main_parham() {
    return 0
}
