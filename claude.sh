#!/usr/bin/env bash

# Helpers for Claude Code: its on-disk layout, and its install.
#
# Claude Code keeps per-project state under ~/.claude/projects/<encoded-cwd>,
# where <encoded-cwd> is the absolute project path with every '/', '.' and '_'
# replaced by '-'. Two consumers need that encoding to agree byte-for-byte
# (the dotfiles claude module that links memory dirs, and any helper that
# registers a new project), so it lives here in exactly one place.

# claude_project_dir_name <absolute-path>
#
# Prints the ~/.claude/projects entry name for the given project path.
#
#   $HOME/Documents/Git/foo     -> -Users-parham-Documents-Git-foo (macOS)
#   $HOME/Documents/Git/foo     -> -home-parham-Documents-Git-foo  (Linux)
#   $HOME/Git/a_b/c.d           -> -Users-parham-Git-a-b-c-d
claude_project_dir_name() {
    local path="${1:?claude_project_dir_name: path required}"
    path="${path%/}"

    # Claude Code maps every character outside [A-Za-z0-9] to '-' (spaces too).
    local name="${path//[^A-Za-z0-9]/-}"

    printf '%s' "${name}"
}

# claude_project_dir <absolute-path>
#
# Prints the full ~/.claude/projects/<encoded> directory for the project.
claude_project_dir() {
    local path="${1:?claude_project_dir: path required}"
    printf '%s/.claude/projects/%s' "${HOME}" "$(claude_project_dir_name "${path}")"
}

# require_claude
#
# Installs Claude Code with Anthropic's native installer, which puts the binary
# in ~/.local/share/claude/versions/<version>, links ~/.local/bin/claude to it
# and keeps it up to date by itself. When the native binary is there, it is
# updated instead, and a Homebrew claude-code cask is removed: Homebrew
# quarantines every cask it downloads, so each upgrade brings a new quarantined
# binary, and Gatekeeper kills one started over SSH, where macOS has no screen
# to ask on. The installer downloads with curl, which sets no quarantine flag.
function require_claude() {
    local native="${HOME}/.local/bin/claude"

    running "require" " claude (native installer)"
    if [[ -x "${native}" ]]; then
        action "require" " claude update"
        "${native}" update || true
    else
        local installer
        if ! installer="$(curl -fsSL https://claude.ai/install.sh)"; then
            message "require" "cannot download the Claude Code installer from claude.ai" "error"
            return 1
        fi
        action "require" " curl -fsSL https://claude.ai/install.sh | bash"
        if ! bash -s <<<"${installer}"; then
            message "require" "the Claude Code installer failed" "error"
            return 1
        fi
    fi

    if command -v brew &>/dev/null; then
        local cask
        for cask in claude-code claude-code@latest; do
            if brew list --cask --versions "${cask}" &>/dev/null; then
                action "require" " brew uninstall --cask ${cask} (the native installer replaces it)"
                brew uninstall --cask "${cask}"
            fi
        done
    fi
}
