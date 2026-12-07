#!/usr/bin/env bash

usage() {
    echo "Kiri - a small container runtime behind the Docker CLI: https://runkiri.com"
    echo
    echo "options:"
    echo "  --replace-docker-desktop  remove Docker Desktop with ALL its images, containers and volumes first"

    # shellcheck disable=1004,2016
    echo '
 _    _      _
| | _(_)_ __(_)
| |/ / | |__| |
|   <| | |  | |
|_|\_\_|_|  |_|
  '
}

root=${root:?"root must be set"}

# kiri brings no docker CLI of its own on the PATH; container-cli installs it from homebrew.
export dependencies=("container-cli")

# kiri is not in the main list of homebrew yet, the cask comes from the tap of its author.
kiri_tap='libracoder/kiri'
kiri_app='/Applications/Kiri.app'
kiri_bin="${kiri_app}/Contents/MacOS/kiri"

# the VM reads these at each start. the default of kiri is 2 CPUs, too few for a parallel test run.
kiri_cpus=6
kiri_memory_mib=8192

kiri_replace_docker_desktop=false

pre_main() {
    for arg in "$@"; do
        case "$arg" in
        --replace-docker-desktop) kiri_replace_docker_desktop=true ;;
        *)
            msg "unknown option: $arg" 'error'
            return 1
            ;;
        esac
    done
}

# kiri_remove_docker_desktop removes Docker Desktop and every image, container and volume in it.
# homebrew --zap moves its data (the VM disk included) to the Trash.
kiri_remove_docker_desktop() {
    if ! brew list --cask --versions docker-desktop &>/dev/null; then
        msg 'docker desktop is not installed'
        return 0
    fi

    msg 'this removes docker desktop with all its images, containers and volumes' 'warn'
    if ! yes_or_no 'kiri' 'remove docker desktop now?'; then
        return 0
    fi

    # privacy permissions can only be reset while the application is still installed.
    tccutil reset All com.docker.docker || true
    osascript -e 'quit app "Docker Desktop"' || true

    if ! HOMEBREW_NO_AUTO_UPDATE=1 brew uninstall --cask --zap --force docker-desktop; then
        msg 'failed to uninstall docker desktop' 'error'
        return 1
    fi

    # the cask leaves links into Docker.app in /usr/local/bin (docker-compose shadows the homebrew one)
    # and the /var/run/docker.sock link into ~/.docker.
    local link
    for link in /usr/local/bin/* /var/run/docker.sock; do
        [ -L "$link" ] || continue
        case "$(readlink "$link")" in
        /Applications/Docker.app/* | "$HOME"/.docker/*)
            action 'kiri' "remove dangling link $link"
            sudo rm -f "$link"
            ;;
        esac
    done

    # docker desktop's helper made the docker hub login in the keychain. the homebrew helper needs a
    # keychain dialog to read it, and a docker pull waits on that dialog. main_parham logs in again.
    security delete-internet-password -s index.docker.io >/dev/null 2>&1 || true

    msg 'empty the Trash to get the disk space of docker desktop back' 'notice'
}

main_brew() {
    if [ "$kiri_replace_docker_desktop" = true ]; then
        kiri_remove_docker_desktop || return 1
    fi

    # HOMEBREW_REQUIRE_TAP_TRUST=1 (set in our shell env) refuses a tap that is not trusted.
    # the trust is here and not in brew.sh, so only a machine that asks for kiri trusts the tap.
    if ! brew trust --tap "${kiri_tap}" >/dev/null 2>&1; then
        msg "failed to trust tap ${kiri_tap}" 'error'
        return 1
    fi

    require_brew_cask "${kiri_tap}/kiri"

    # a quarantined app waits for the gatekeeper dialog on its first start, and the command line
    # waits with it. the app is notarized; we trust the tap above, so we accept the app here.
    xattr -dr com.apple.quarantine "${kiri_app}" 2>/dev/null || true
}

kiri_configure_vm() {
    local vm_json="$HOME/.kiri/vm.json"

    mkdir -p "$HOME/.kiri"
    [ -f "$vm_json" ] || echo '{}' >"$vm_json"

    local merged
    if ! merged=$(jq --argjson cpus "$kiri_cpus" --argjson memory "$kiri_memory_mib" \
        '.cpus = $cpus | .memory_mib = $memory' "$vm_json"); then
        msg "failed to update $vm_json" 'error'
        return 1
    fi
    echo "$merged" >"$vm_json"
    msg "vm: ${kiri_cpus} CPUs, ${kiri_memory_mib} MiB of memory"
}

main() {
    if [ ! -x "$kiri_bin" ]; then
        msg "$kiri_bin not found" 'error'
        return 1
    fi

    kiri_configure_vm || return 1

    # --use makes kiri the current docker context, the agent starts the engine at login, and
    # --no-domains skips *.kiri.local and /var/run/docker.sock, the two steps that ask for a password.
    # run `kiri setup --docker-socket` later if a tool needs /var/run/docker.sock.
    if ! "$kiri_bin" setup --use --no-domains; then
        msg 'kiri setup failed' 'error'
        return 1
    fi

    local timeout=60 elapsed=0
    until docker --context kiri info &>/dev/null; do
        if [ "$elapsed" -ge "$timeout" ]; then
            msg "kiri engine did not answer within ${timeout} seconds, see ~/.kiri/daemon.log" 'error'
            return 1
        fi
        sleep 5
        elapsed=$((elapsed + 5))
    done

    msg "$("$kiri_bin" --version)"
    msg "docker context: $(docker context show)"
}

main_parham() {
    if command -v gopass &>/dev/null; then
        msg 'logging into Docker Hub'
        if ! gopass show -o token/docker/cli | docker login --username 1995parham --password-stdin docker.io; then
            msg 'failed to login to Docker Hub' 'error'
            return 1
        fi
    fi
}
