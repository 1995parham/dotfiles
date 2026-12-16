#!/usr/bin/env bash

usage() {
    echo "claude - Claude Code, Anthropic's coding agent in the terminal, with the language servers its *-lsp plugins start"

    # shellcheck disable=1004,2016
    echo '
      _                 _
  ___| | __ _ _   _  __| | ___
 / __| |/ _` | | | |/ _` |/ _ \
| (__| | (_| | |_| | (_| |  __/
 \___|_|\__,_|\__,_|\__,_|\___|
  '
}

root=${root:?"root must be set"}

# Language servers behind the *-lsp plugins. A plugin only tells Claude Code
# which command to start; without the binary on PATH every LSP call fails with
# ENOENT. Packaged system-wide rather than with npm -g where possible: an npm
# global lives inside one nvm Node version and disappears when the default
# version changes. The TypeScript server is the one built into TypeScript 7
# (tsc --lsp); typescript-language-server needs tsserver.js, which TypeScript 7
# no longer ships.
CLAUDE_LSP_NPM=(pyright typescript)

# rust-analyzer has no npm package. Where the package manager has none either,
# rustup ships it as a component; its proxy lands in ~/.cargo/bin, which has to
# be on PATH for the plugin to find it.
claude_lsp_rustup() {
    if ! command -v rustup &>/dev/null; then
        msg "rustup not found; install it, then rerun for rust-analyzer" "warn"
        return 0
    fi
    action "require" " rustup component add rust-analyzer"
    rustup component add rust-analyzer
}

# The AUR package owns the Claude Code binary on Arch, so Claude must not
# update itself there; everywhere else the native installer keeps it current.
# The switch goes into Claude's system-wide drop-in folder, which only root can
# write and which Claude reads over the user's settings, so the user's
# settings.json stays the same on every machine.
claude_pacman_managed_settings() {
    local src="${root}/claude/managed-settings.d/pacman-autoupdater.json"
    local dest="/etc/claude-code/managed-settings.d/pacman-autoupdater.json"

    if cmp -s "${src}" "${dest}"; then
        return 0
    fi
    action "claude" "install ${dest} (no self-update for the AUR package)"
    sudo install -D -m 644 -o root -g root "${src}" "${dest}"
}

main_brew() {
    # The native installer, not the claude-code@latest cask: Homebrew
    # quarantines each cask upgrade, and Gatekeeper kills the new binary when
    # it starts over SSH. require_claude (dotfiles.lib) removes the cask.
    require_claude
    require_brew pyright typescript rust-analyzer
}

main_pacman() {
    require_aur claude-code
    claude_pacman_managed_settings
    require_pacman pyright rust-analyzer
    # Arch packages TypeScript 6 (6.0.3 on 2026-11-23), which has no language
    # server: tsc --lsp came with 7. Take it from npm until the package is 7.
    require_npm typescript
}

main_apt() {
    # Ubuntu has no official Claude Code apt repository; require_claude
    # (dotfiles.lib) uses Anthropic's native installer.
    require_claude

    # Ubuntu packages none of the language servers.
    if command -v npm &>/dev/null; then
        require_npm "${CLAUDE_LSP_NPM[@]}"
    else
        msg "npm not found; install Node, then rerun for the Claude LSP servers" "warn"
    fi
    claude_lsp_rustup
}

main_xbps() {
    msg "Claude Code not available for xbps, install manually via npm" "warn"
    if yes_or_no "claude" "Install via npm instead?"; then
        require_npm @anthropic-ai/claude-code "${CLAUDE_LSP_NPM[@]}"
        claude_lsp_rustup
    else
        return 1
    fi
}

main_pkg() {
    msg "Claude Code not available for termux pkg, install manually via npm" "warn"
    if yes_or_no "claude" "Install via npm instead?"; then
        require_npm @anthropic-ai/claude-code "${CLAUDE_LSP_NPM[@]}"
        claude_lsp_rustup
    else
        return 1
    fi
}

main() {
    mkdir -p "${HOME}/.claude"
}
