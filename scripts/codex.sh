#!/usr/bin/env bash

usage() {
    echo "codex - Codex, OpenAI's coding agent in the terminal"

    # shellcheck disable=1004,2016
    echo '
               _
  ___ ___   __| | _____  __
 / __/ _ \ / _` |/ _ \ \/ /
| (_| (_) | (_| |  __/>  <
 \___\___/ \__,_|\___/_/\_\
  '
}

# OpenAI's standalone installer puts the releases in ~/.codex/packages and links
# ~/.local/bin/codex to the current one. Running it again is how it updates.
codex_standalone() {
    local installer

    if ! installer="$(curl -fsSL https://chatgpt.com/codex/install.sh)"; then
        msg "cannot download the Codex installer from chatgpt.com" "error"
        return 1
    fi

    # The installer adds a PATH block to ~/.zprofile or ~/.bash_profile when
    # ~/.local/bin is not on PATH, and those are links into this repository.
    # The shared startup files own PATH, so it must always find it there.
    # CODEX_NON_INTERACTIVE also stops it from starting Codex at the end.
    action "codex" "curl -fsSL https://chatgpt.com/codex/install.sh | sh"
    if ! PATH="${HOME}/.local/bin:${PATH}" CODEX_NON_INTERACTIVE=1 sh -s <<<"${installer}"; then
        msg "the Codex installer failed" "error"
        return 1
    fi
}

main_brew() {
    # Not the codex cask, for the reason in claude.sh: Homebrew quarantines each
    # cask upgrade, and Gatekeeper kills the new binary when it starts over SSH.
    codex_standalone
}

main_pacman() {
    require_pacman openai-codex
}

main_apt() {
    codex_standalone
}

# On macOS the login goes to the Keychain, never to the plain text
# ~/.codex/auth.json. Codex writes its own settings and the projects it trusts
# into config.toml, so the file is made once and not linked to this repository.
codex_keychain() {
    local config="${HOME}/.codex/config.toml"

    if [[ ! -e "${config}" ]]; then
        action "codex" "keep the login in the Keychain (${config})"
        echo 'cli_auth_credentials_store = "keyring"' >"${config}"
    elif ! grep -qE '^cli_auth_credentials_store[[:space:]]*=[[:space:]]*"keyring"' "${config}"; then
        msg "add cli_auth_credentials_store = \"keyring\" at the top of ${config}, then run codex login" "warn"
    fi
}

main() {
    mkdir -p "${HOME}/.codex"

    if [[ "${OSTYPE}" == "darwin"* ]]; then
        codex_keychain
    fi
}
