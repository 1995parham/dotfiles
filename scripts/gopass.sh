#!/usr/bin/env bash

usage() {
    echo "gopass for managing passwords"
    # shellcheck disable=1004,2016
    echo '
  __ _  ___  _ __   __ _ ___ ___
 / _` |/ _ \| |_ \ / _` / __/ __|
| (_| | (_) | |_) | (_| \__ \__ \
 \__, |\___/| .__/ \__,_|___/___/
 |___/      |_|
  '
}

main_apt() {
    gopass-upstall
}

main_brew() {
    require_brew gopass

    # puente (elpasaporte/puente) is the browser extension; its host starts
    # gpg-agent and works around the open-files limit of macOS before it runs
    # pilar (elpasaporte/pilar), gopass-jsonapi with what puente needs, such
    # as the folder icons of the store. The formula builds pilar, so the
    # gopass-jsonapi formula is not needed on a Mac.
    require_brew elpasaporte/tap/puente-host
    # require_brew only installs; a newer host brings a newer pilar.
    brew upgrade --formula elpasaporte/tap/puente-host

    # also allow the unpacked build that Chrome loads from the extension's clone;
    # Chrome derives its ID from the folder, so a build loaded from elsewhere
    # needs its own --extension-id here.
    msg 'register the puente host with every browser that has a profile'
    puente-setup --extension-id nmlipgjeejicjaapphmmonmlfkecmnoi install
}

main_pacman() {
    require_pacman gopass gopass-jsonapi

    gopass-chrome-host
}

# register the gopass-jsonapi native host with the Chrome versions installed.
gopass-chrome-host() {
    local found=false

    if command -v google-chrome-stable &>/dev/null; then
        found=true
        msg 'install gopass-jsonapi native host for google chrome'
        gopass-jsonapi configure --browser chrome ||
            msg 'the native host for google chrome was not installed' 'error'
    fi

    if command -v google-chrome-beta &>/dev/null; then
        found=true
        msg 'install gopass-jsonapi native host for google chrome beta'
        gopass-jsonapi configure --browser chrome \
            --path ~/.config/google-chrome-beta \
            --manifest-path ~/.config/google-chrome-beta/NativeMessagingHosts/com.justwatch.gopass.json ||
            msg 'the native host for google chrome beta was not installed' 'error'
    fi

    if [[ "${found}" == false ]]; then
        msg 'google chrome is not installed; run ./start.sh gopass again after installing it' 'notice'
    fi
}

gopass-upstall() {
    msg "installing gopass from github"

    require_github_release "gopasspw/gopass" "gopass" "gopass_\${version#v}_linux_amd64" "deb"

    msg "$(gopass version)"
}

# puente, the browser extension, is not in a store yet: clone it and build the
# folder that the browser loads with "Load unpacked". Its manifest has a key,
# so the extension ID is the same wherever the folder is.
puente() {
    local dir="${HOME}/.local/share/puente"
    local url="https://github.com/elpasaporte/puente"
    if [[ "${PROFILE:-${USER}}" == "parham" ]]; then
        # the clone that keys declares in scripts/repositories/github.sh
        dir="${HOME}/Documents/Git/parham/elpasaporte/puente"
        url="git@github.com:elpasaporte/puente.git"
    fi

    if [[ -d "${dir}/.git" ]]; then
        msg "update puente in ${dir}"
        git -C "${dir}" pull --ff-only || msg "puente has local changes; it was not updated" "notice"
    else
        msg "clone puente into ${dir}"
        mkdir -p "$(dirname "${dir}")"
        git clone "${url}" "${dir}" || return 1
    fi

    # -o format: develop only copies files, and the formatter needs node.
    make -C "${dir}" -o format develop >/dev/null || return 1
    msg "load ${dir}/chrome with \"Load unpacked\" in chrome://extensions (developer mode)"
}

main() {
    puente || msg "puente was not built" "error"

    # Most sites require user verification for a passkey. gopass reports it
    # only with this option, so without it pilar refuses the ceremony and the
    # browser saves the passkey in its own store instead. The Touch ID prompt
    # that opens gopass's age keyring then counts as verified. gopass reads
    # it only from the user's config, never from the store's.
    msg "let gopass verify the user of a passkey"
    gopass config passkey.user-verification true >/dev/null ||
        msg "passkey.user-verification was not set" "error"

    # parham always gets the store; everyone else is asked first.
    if [[ "${PROFILE:-${USER}}" != "parham" ]] &&
        ! yes_or_no "gopass" "clone the password repository?"; then
        msg "skipping the password repository" "notice"
        return 0
    fi

    msg "clone the password repository"
    # one store, encrypted with age to the keys in its .age-recipients; the
    # keyring that holds the key comes from the keys repository.
    gopass clone --crypto age git@github.com:1995parham/passwords || true
}

main_elaheh() {
    # gopass seeds the store's git identity from $USER and leaves the email
    # empty, so it then refuses its own commits with "Git Email not set".
    # core.autosync and core.autopush are on, so every saved secret commits
    # and pushes through this identity -- it has to be right.
    store="${HOME}/.local/share/gopass/stores/root"
    if [[ -d "${store}/.git" ]]; then
        git -C "${store}" config user.name "Elaheh Dastan"
        git -C "${store}" config user.email "elahe.dstn@gmail.com"
    fi
}
