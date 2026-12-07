#!/usr/bin/env bash

ip_country_url="https://ipapi.co/json/"

# helper function to detect current country from IP
function _get_current_country() {
    local response http_code body country

    response=$(curl -f -m 10 -s -w "\n%{http_code}" "$ip_country_url" 2>/dev/null)
    http_code=$(echo "$response" | tail -1)
    body=$(echo "$response" | sed '$d')

    if [[ "$http_code" -ne 200 ]]; then
        return 1
    fi

    country=$(echo "$body" | jq -r '.country_name' 2>/dev/null)
    if [[ -z "$country" || "$country" == "null" ]]; then
        return 1
    fi

    echo "$country"
}

# check being in the specific country
function require_country() {
    local country current_country
    country=${1:?"country is required"}

    if ! current_country="$(_get_current_country)" || [[ -z "${current_country}" ]]; then
        message "country" "󰈻 failed to detect current country" "error"
        return 1
    fi

    if [[ "${current_country,,}" != "${country,,}" ]]; then
        message "country" "󰈻 please be in ${country} instead of ${current_country}" "error"
        return 1
    fi

    return 0
}

# check not being in the specific country
function not_require_country() {
    local country current_country
    country=${1:?"country is required"}

    if ! current_country="$(_get_current_country)" || [[ -z "${current_country}" ]]; then
        message "country" "󰈻 failed to detect current country" "error"
        return 1
    fi

    if [[ "${current_country,,}" == "${country,,}" ]]; then
        message "country" "󰈻 please be in another country instead of ${country}" "error"
        return 1
    fi

    return 0
}

# connectivity check for the given host using icmp.
function require_host() {
    host=${1:?"host is required"}
    if ping -q -c 1 "${host}" >/dev/null 2>&1; then
        message "host" "✅ ${host} is reachable"
    else
        message "host" "󰈂 please make sure you have access to ${host}" 'error'
        return 1
    fi
}

# remove packages using pacman
function not_require_pacman() {
    declare -a to_remove_pkg
    to_remove_pkg=()

    for pkg in "$@"; do
        running "not require" " pacman ${pkg}"
        if [[ "$(pacman -Qq "${pkg}" 2>/dev/null)" = "${pkg}" ]]; then
            to_remove_pkg+=("${pkg}")
        fi
    done

    if [[ ${#to_remove_pkg[@]} -ne 0 ]]; then
        action "not require" " pacman uninstall ${to_remove_pkg[*]}"
        sudo pacman -Rsu "${to_remove_pkg[@]}"
    fi
}

# install packages using pkg
function require_pkg() {
    declare -a to_install_pkg
    to_install_pkg=()

    for pkg in "$@"; do
        running "require" " pkg ${pkg}"
        if ! pkg list-installed | grep "${pkg}" &>/dev/null; then
            to_install_pkg+=("${pkg}")
        fi
    done

    if [[ ${#to_install_pkg[@]} -ne 0 ]]; then
        action "require" " pkg install ${to_install_pkg[*]}"
        pkg install -y "${to_install_pkg[@]}"
    fi
}

# install packages using brew
function require_brew() {
    declare -a to_install_pkg
    to_install_pkg=()

    for pkg in "$@"; do
        running "require" " brew ${pkg}"
        # brew list knows an installed package by its short name, also when it came from a tap.
        if ! brew list --versions "${pkg##*/}" &>/dev/null; then
            to_install_pkg+=("${pkg}")
        fi
    done

    if [[ ${#to_install_pkg[@]} -ne 0 ]]; then
        action "require" " brew install ${to_install_pkg[*]}"
        brew install --formula "${to_install_pkg[@]}"
    fi
}

# install packages using brew fetch-HEAD
function require_brew_head() {
    for pkg in "$@"; do
        running "require" " brew head ${pkg}"
        if ! brew list --versions "${pkg}" &>/dev/null; then
            action "require" " brew install --fetch ${pkg}"
            brew install --HEAD "${pkg}"
        else
            action "require" " brew upgrade --fetch-HEAD ${pkg}"
            brew upgrade --fetch-HEAD "${pkg}"
        fi
    done
}

# install packages using brew cask
function require_brew_cask() {
    for pkg in "$@"; do
        running "require" " brew cask ${pkg}"
        # brew list knows an installed cask by its short name, also when it came from a tap.
        if ! brew list --cask --versions "${pkg##*/}" &>/dev/null; then
            action "require" " brew install --cask ${pkg}"
            brew install --cask "${pkg}"
        fi
    done
}

# install packages using snap
function require_snap() {
    action "require" " snap install $* (snap ignore installed package itself)"
    sudo snap install "$@"
}

# install packages using apt
function require_apt() {
    declare -a to_install_pkg
    to_install_pkg=()

    for pkg in "$@"; do
        running "require" " apt ${pkg}"
        if ! dpkg -s "${pkg}" &>/dev/null; then
            to_install_pkg+=("${pkg}")
        fi
    done

    if [[ ${#to_install_pkg[@]} -ne 0 ]]; then
        # apt-get, not apt: apt says itself that its command line is not stable for scripts.
        action "require" " apt-get install ${to_install_pkg[*]}"
        sudo apt-get -qy install "${to_install_pkg[@]}"
    fi
}

# add a third-party apt repository that is signed with its own key.
#
# the key goes to /etc/apt/keyrings/<name>.gpg and the repository names it with signed-by, so
# the key can sign this repository only. a key in /etc/apt/trusted.gpg.d (or apt-key) could
# sign every repository of the machine.
#
# Arguments:
#   $1: name - names the keyring and the .list file
#   $2: key_url - where the signing key is, armored or binary
#   $3: uri - the repository
#   $4: suite - for example "$(lsb_release -cs)", "stable" or "any"
#   $5...: components - defaults to "main"
# Example: require_apt_repo hashicorp https://apt.releases.hashicorp.com/gpg \
#              https://apt.releases.hashicorp.com "$(lsb_release -cs)"
function require_apt_repo() {
    local name=${1:?"repository name is required"}
    local key_url=${2:?"key url is required"}
    local uri=${3:?"repository uri is required"}
    local suite=${4:?"suite is required"}
    shift 4

    local components="main"
    if [[ $# -gt 0 ]]; then
        components="$*"
    fi

    # the two directories can be set from outside so that the unit tests write to a sandbox.
    local keyrings_dir=${APT_KEYRINGS_DIR:-/etc/apt/keyrings}
    local sources_dir=${APT_SOURCES_DIR:-/etc/apt/sources.list.d}
    local keyring="${keyrings_dir}/${name}.gpg"
    local list="${sources_dir}/${name}.list"

    local entry
    entry="deb [arch=$(dpkg --print-architecture) signed-by=${keyring}] ${uri} ${suite} ${components}"

    running "require" " apt repository ${name}"
    if [[ -s "${keyring}" ]] && [[ "$(cat "${list}" 2>/dev/null)" == "${entry}" ]]; then
        return 0
    fi

    action "require" " apt repository ${name}: ${uri} ${suite} ${components}"

    local key
    key=$(mktemp)
    if ! curl -fsSL "${key_url}" -o "${key}"; then
        message "require" "failed to download the key of ${name} from ${key_url}" "error"
        rm -f "${key}"
        return 1
    fi

    # signed-by with a .gpg file wants the binary form.
    if grep -q "BEGIN PGP PUBLIC KEY BLOCK" "${key}"; then
        if ! gpg --batch --yes --dearmor -o "${key}.gpg" "${key}"; then
            message "require" "failed to read the key of ${name}" "error"
            rm -f "${key}" "${key}.gpg"
            return 1
        fi
        mv "${key}.gpg" "${key}"
    fi

    # mkdir, cp and chmod, not install(1): start.sh has a function with that name.
    sudo mkdir -p -m 0755 "${keyrings_dir}"
    sudo cp "${key}" "${keyring}"
    sudo chmod 0644 "${keyring}"
    rm -f "${key}"

    echo "${entry}" | sudo tee "${list}" >/dev/null
    sudo apt-get update -qq
}

# install packages using pacman
function require_pacman() {
    declare -a to_install_pkg
    to_install_pkg=()

    for pkg in "$@"; do
        running "require" " pacman ${pkg}"
        if ! pacman -Qi "${pkg}" &>/dev/null; then
            to_install_pkg+=("${pkg}")
        fi
    done

    if [[ ${#to_install_pkg[@]} -ne 0 ]]; then
        action "require" " pacman -S ${to_install_pkg[*]}"
        sudo pacman -S --noconfirm --needed "${to_install_pkg[@]}"
    fi
}

# install packages using xbps
function require_xbps() {
    declare -a to_install_pkg
    to_install_pkg=()

    for pkg in "$@"; do
        running "require" " xbps ${pkg}"
        if ! xbps-query "${pkg}" &>/dev/null; then
            to_install_pkg+=("${pkg}")
        fi
    done

    if [[ ${#to_install_pkg[@]} -ne 0 ]]; then
        action "require" " xbps-install -Sy ${to_install_pkg[*]}"
        sudo xbps-install -Sy "${to_install_pkg[@]}"
    fi
}

# install packages from AUR using yay
function require_aur() {
    if [[ -z "$(command -v yay)" ]]; then
        message "require" "yay command does not exist, so there is no support for aur, use 'allow_no_aur' to bypass aur" "error"

        if [[ "${allow_no_aur:-false}" = true ]]; then
            return 0
        else
            return 1
        fi
    fi

    for pkg in "$@"; do
        running "require" " arch users repository ${pkg}"
        if (! pacman -Q "${pkg}" &>/dev/null); then
            # -S and not -Sy: a sync of the databases with no upgrade is a partial upgrade,
            # which arch does not support.
            action "require" " yay -S ${pkg}"
            yay -S --needed --sudoloop --noconfirm "${pkg}"
        elif [[ "${pkg}" =~ .*-git ]]; then
            if sudo -l; then
                action "require" " yay -S ${pkg} to upgrade -git package"
                yay -S --sudoloop --noconfirm "${pkg}" || true
            fi
        fi
    done
}

# install tools for neovim using manson
function require_mason() {
    for pkg in "$@"; do
        action "require" " neovim + mason ${pkg}"
        nvim "+MasonInstall ${pkg}" --headless +qall 2>/dev/null
    done
}

# install go package
function require_go() {
    pkg=${1:?"package is required"}
    version=${2:-"latest"}
    action "require" " go ${pkg} @ ${version}"
    go install "${pkg}@${version}" 2>/dev/null
}

function require_pip() {
    for pkg in "$@"; do
        # do not upgrade when user request a specific version.
        not_specific_version=true
        if [[ "${pkg}" == *@* ]]; then
            not_specific_version=false
        fi
        # remove version specification and remaining
        # spaces.
        name=${pkg%%@*}
        name=$(echo "${name}" | xargs)

        running "require" " python ${name} (${pkg})"
        if ${not_specific_version} && (pipx list | grep "${name}" &>/dev/null); then
            action "require" " pipx upgrade ${name} (${pkg})"
            pipx upgrade "${name}"
        else
            if ${not_specific_version}; then
                action "require" " pipx install ${name} (${pkg})"
                pipx install --include-deps "${pkg}"
            else
                action "require" " pipx install by force ${name} (${pkg})"
                pipx install --include-deps --force "${pkg}"
            fi
        fi
    done
}

function require_npm() {
    for pkg in "$@"; do
        action "require" "󰎙 node ${pkg}"
        if ! (npm list -g "${pkg}" &>/dev/null); then
            if [[ "$OSTYPE" == "darwin"* ]]; then
                npm install -g "${pkg}"
            else
                sudo npm install -g "${pkg}"
            fi
        fi
    done
}

# check and add the given hostname, address pair into /etc/hosts.
function require_hosts_record() {
    local address
    local name
    address=${1:?"address is required"}
    name=${2:?"name is required"}

    message 'hosts' "add mapping from $name to $address"

    if [[ ! -f /etc/hosts ]]; then
        printf "# Static table lookup for hostnames.\n# See hosts(5) for details." | sudo tee /etc/hosts
    fi

    # find existing instances in the host file and save the line numbers
    local host_entry
    host_entry=$(printf "%s\t%s" "${address}" "${name}")

    message 'hosts' "the host entry is $host_entry"

    local matches_in_hosts

    if ! matches_in_hosts="$(grep -n -e '\s'"$name" /etc/hosts | cut -f1 -d:)"; then
        message "hosts" "adding new hosts entry"
        echo "$host_entry" | sudo tee -a /etc/hosts >/dev/null
    else
        if [ -n "$matches_in_hosts" ]; then
            message "hosts" "updating existing hosts entry"

            # iterate over the line numbers on which matches were found
            while read -r line_number; do
                # replace the text of each line with the desired host entry
                if [[ "$OSTYPE" == "darwin"* ]]; then
                    sudo sed -i '' "${line_number}s/.*/${host_entry}/" /etc/hosts
                else
                    sudo sed -i "${line_number}s/.*/${host_entry}/" /etc/hosts
                fi
            done <<<"$matches_in_hosts"
        else
            message "hosts" "adding new hosts entry"
            echo "$host_entry" | sudo tee -a /etc/hosts >/dev/null
        fi
    fi
}

function require_systemd_kernel_parameter() {
    local new_kernel_parameter=${1:?"new parameter required"}

    for configuration in /boot/loader/entries/*.conf; do
        echo
        message 'systemd-boot' "updating ${configuration}"
        echo
        message 'systemd-boot' "$(grep options "${configuration}")"

        case "${new_kernel_parameter}" in
        +*)
            _add_systemd_kernel_parameter "${configuration}" "${new_kernel_parameter:1}"
            ;;
        -*)
            _remove_systemd_kernel_parameter "${configuration}" "${new_kernel_parameter:1}"
            ;;
        *)
            _add_systemd_kernel_parameter "${configuration}" "${new_kernel_parameter}"
            ;;
        esac

        message 'systemd-boot' "$(grep options "${configuration}")"
        echo
        echo
    done
}

function _add_systemd_kernel_parameter() {
    local configuration=${1:?"systemd-boot loader configuration required"}
    local new_kernel_parameter=${2:?"new parameter required"}

    local kernel_parameters
    declare -a kernel_parameters
    IFS=' ' read -ra kernel_parameters <<<"$(grep options "${configuration}")"

    local output
    output=$(echo -n "current kernel_parameters: |")
    output="${output}"$(printf "%s|" "${kernel_parameters[@]}")
    message 'systemd-boot' "${output}"

    for kernel_parameter in "${kernel_parameters[@]}"; do
        if [[ "${kernel_parameter}" == "${new_kernel_parameter}" ]]; then
            message "systemd-boot" "kernel_parameter ${new_kernel_parameter} already exists"
            return 0
        fi
    done
    kernel_parameters+=("${new_kernel_parameter}")

    sudo sed -i -e "s|^options.*$|${kernel_parameters[*]}|" "${configuration}"
}

function _remove_systemd_kernel_parameter() {
    local configuration=${1:?"systemd-boot loader configuration required"}
    local new_kernel_parameter=${2:?"new parameter required"}

    local kernel_parameters
    declare -a kernel_parameters
    IFS=' ' read -ra kernel_parameters <<<"$(grep options "${configuration}")"

    local output
    output=$(echo -n "current kernel_parameters: |")
    output="${output}"$(printf "%s|" "${kernel_parameters[@]}")
    message 'systemd-boot' "${output}"

    local found=0
    for index in "${!kernel_parameters[@]}"; do
        if [[ "${kernel_parameters[${index}]}" == "${new_kernel_parameter}" ]]; then
            unset "kernel_parameters[${index}]"
            found=1
        fi
    done

    if [[ "${found}" -eq 1 ]]; then
        sudo sed -i -e "s|^options.*$|${kernel_parameters[*]}|" "${configuration}"
    fi
}
