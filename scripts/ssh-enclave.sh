#!/usr/bin/env bash

usage() {
    echo "make an ssh key in the Secure Enclave of this Mac, with Touch ID"
    echo "  ssh-enclave            the personal key, ~/.ssh/id_ecdsa_sk"
    echo "  ssh-enclave <company>  the key of a company, ~/.ssh/<company>_ecdsa_sk"

    # shellcheck disable=1004,2016
    echo '
         _                           _
 ___ ___| |__         ___ _ __   ___| | __ ___   _____
/ __/ __| |_ \ _____ / _ \ |_ \ / __| |/ _` \ \ / / _ \
\__ \__ \ | | |_____|  __/ | | | (__| | (_| |\ V /  __/
|___/___/_| |_|      \___|_| |_|\___|_|\__,_| \_/ \___|
    '
}

# apple's bridge between openssh and the keys of the Secure Enclave
provider="/usr/lib/ssh-keychain.dylib"

main_pacman() {
    msg "the Secure Enclave is only on a Mac" "error"
    return 1
}

main_xbps() {
    msg "the Secure Enclave is only on a Mac" "error"
    return 1
}

main_apt() {
    msg "the Secure Enclave is only on a Mac" "error"
    return 1
}

main_pkg() {
    msg "the Secure Enclave is only on a Mac" "error"
    return 1
}

main_brew() {
    # sc_auth and the provider are part of macOS, so there is nothing to install
    local version
    version="$(sw_vers -productVersion)"
    if [[ "${version%%.*}" -lt 26 ]]; then
        msg "macOS 26 or later is needed, this is ${version}" "error"
        return 1
    fi
}

# writes a handle for every identity of the Secure Enclave into a directory, as
# id_ecdsa_sk_rk_<label>. a handle is not secret, it only names the key.
# ssh-keygen asks for a PIN that these keys do not have, and askpass answers
# that with an empty line.
export_handles() {
    (
        cd "$1" &&
            SSH_ASKPASS=/usr/bin/true SSH_ASKPASS_REQUIRE=force \
                /usr/bin/ssh-keygen -w "${provider}" -K -N "" </dev/null >/dev/null 2>&1
    )
}

# the browser needs no token that can change the keys of the account. -y skips
# this, because nobody is there to paste.
offer_github() {
    if [[ "${yes_to_all:-0}" == 1 ]]; then
        return 0
    fi

    msg "a key belongs to one GitHub account only, check which one the browser is signed in to" "notice"
    if yes_or_no "ssh-enclave" "copy $1 and open the page of GitHub to add it?"; then
        pbcopy <"$1"
        open "https://github.com/settings/ssh/new"
        msg "add it again with the type 'Signing Key' to have verified commits" "notice"
    fi
}

main() {
    local use="${1:-personal}"
    if [[ ! "${use}" =~ ^[a-z0-9][a-z0-9_-]*$ ]]; then
        msg "'${use}' is not a valid name, use a-z, 0-9, - and _" "error"
        return 1
    fi

    # the same labels and file names as llavero
    local host label comment key
    local name="${PROFILE:-${USER}}"
    host="$(scutil --get LocalHostName)"
    label="ssh ${use} ${host}"
    if [[ "${use}" == "personal" ]]; then
        comment="${name}@${host}"
        key="${HOME}/.ssh/id_ecdsa_sk"
    else
        comment="${name}@${host} ${use}"
        key="${HOME}/.ssh/${use}_ecdsa_sk"
    fi

    local file
    for file in "${key}" "${key}.pub"; do
        if [[ -e "${file}" ]]; then
            msg "${file} is already there, nothing is changed" "warn"
            if [[ -f "${key}.pub" ]]; then
                offer_github "${key}.pub"
            fi
            return 0
        fi
    done

    local tmp handle
    tmp="$(mktemp -d)"
    handle="${tmp}/id_ecdsa_sk_rk_${label}"

    # an identity can be there without its file, e.g. when ~/.ssh was lost
    export_handles "${tmp}" || true
    if [[ -f "${handle}" ]]; then
        msg "'${label}' is already in the Secure Enclave, only its file is written" "notice"
    else
        if ! yes_or_no "ssh-enclave" "make '${label}' in the Secure Enclave for ${key}?"; then
            rm -rf "${tmp}"
            return 1
        fi

        # p-256-ne cannot leave the Secure Enclave, and bio asks for Touch ID at each use
        if ! /usr/sbin/sc_auth create-ctk-identity -l "${label}" -k p-256-ne -t bio -N "${comment}"; then
            msg "sc_auth did not make the key" "error"
            rm -rf "${tmp}"
            return 1
        fi

        # start from an empty directory, ssh-keygen asks before it overwrites a file
        rm -rf "${tmp}"
        mkdir -m 700 "${tmp}"
        export_handles "${tmp}" || true
        if [[ ! -f "${handle}" || ! -f "${handle}.pub" ]]; then
            msg "the key is made but ssh-keygen gave no file for '${label}', run this script again" "error"
            rm -rf "${tmp}"
            return 1
        fi
    fi

    mkdir -p "${HOME}/.ssh"
    chmod 700 "${HOME}/.ssh"
    # not install(1): the framework has a function with that name
    cp "${handle}" "${key}"
    chmod 600 "${key}"

    # ssh-keygen writes "ssh:" as the comment of every key
    local type blob
    read -r type blob _ <"${handle}.pub"
    echo "${type} ${blob} ${comment}" >"${key}.pub"
    chmod 644 "${key}.pub"
    rm -rf "${tmp}"

    ok "ssh-enclave" "${key}"
    /usr/bin/ssh-keygen -lf "${key}.pub"
    cat "${key}.pub"

    if ! grep -qsiE "^[[:space:]]*SecurityKeyProvider" "${HOME}/.ssh/config" "${HOME}"/.ssh/*.cfg; then
        msg "add 'SecurityKeyProvider ${provider}' under 'Host *' in ~/.ssh/config, ssh needs it for this key" "warn"
    fi
    offer_github "${key}.pub"
}
