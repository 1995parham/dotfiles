#!/usr/bin/env bash

# Get the latest version tag from GitHub releases
_github_release_get_latest_version() {
    local repo=$1

    # Without a token the API allows 60 calls an hour per address, and a shared
    # CI runner often has none left (403). GitHub Actions passes its job token
    # as GITHUB_TOKEN; gh users have GH_TOKEN.
    local token=${GITHUB_TOKEN:-${GH_TOKEN:-}}
    local auth=()
    if [[ -n "${token}" ]]; then
        auth=(-H "Authorization: Bearer ${token}")
    fi

    local version
    # ${auth[@]+...}: an empty array under set -u fails on bash 3.2 (macOS)
    version=$(curl -fsSL ${auth[@]+"${auth[@]}"} "https://api.github.com/repos/${repo}/releases/latest" |
        grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/')

    if [[ -z "${version}" ]]; then
        message "github-release" "Failed to fetch latest version for ${repo}" "error"
        return 1
    fi

    echo "${version}"
    return 0
}

# Download a release file from GitHub
_github_release_download() {
    local download_url=$1
    local temp_file=$2

    if ! curl -fsSL -o "${temp_file}" "${download_url}"; then
        message "github-release" "Failed to download from ${download_url}" "error"
        return 1
    fi

    return 0
}

# Extract tar.gz or tgz archive
_github_release_extract_tar_gz() {
    local archive_file=$1
    local extract_dir=$2

    tar -xzf "${archive_file}" -C "${extract_dir}"
}

# Extract tar.xz archive
_github_release_extract_tar_xz() {
    local archive_file=$1
    local extract_dir=$2

    tar -xJf "${archive_file}" -C "${extract_dir}"
}

# Extract tar.bz2 archive
_github_release_extract_tar_bz2() {
    local archive_file=$1
    local extract_dir=$2

    tar -xjf "${archive_file}" -C "${extract_dir}"
}

# Extract zip archive
_github_release_extract_zip() {
    local archive_file=$1
    local extract_dir=$2

    unzip -q "${archive_file}" -d "${extract_dir}"
}

# Handle DMG installation (macOS only)
_github_release_extract_dmg() {
    local dmg_file=$1
    local temp_dir=$2

    # Check if we're on a macOS system
    if [[ "$(uname -s)" != "Darwin" ]]; then
        message "github-release" ".dmg files are only supported on macOS systems" "error"
        return 1
    fi

    # Check if hdiutil is available
    if ! command -v hdiutil &>/dev/null; then
        message "github-release" "hdiutil not found - required for mounting DMG files" "error"
        return 1
    fi

    message "github-release" "Mounting DMG..." "info"

    local mount_point
    mount_point=$(hdiutil attach "${dmg_file}" -nobrowse -readonly | grep '/Volumes/' | awk '{print $3}')

    if [[ -z "${mount_point}" ]]; then
        message "github-release" "Failed to mount DMG" "error"
        return 1
    fi

    local app_bundle
    app_bundle=$(find "${mount_point}" -maxdepth 1 -name "*.app" -print -quit)

    if [[ -z "${app_bundle}" ]]; then
        message "github-release" "No .app bundle found in DMG" "error"
        hdiutil detach "${mount_point}" -quiet
        return 1
    fi

    message "github-release" "Installing app to /Applications..." "info"
    sudo cp -R "${app_bundle}" /Applications/

    hdiutil detach "${mount_point}" -quiet
    return 0
}

# Handle DEB installation (Debian/Ubuntu only)
_github_release_extract_deb() {
    local deb_file=$1
    local temp_dir=$2

    # Check if we're on a Linux system
    if [[ "$(uname -s)" != "Linux" ]]; then
        message "github-release" ".deb files are only supported on Linux systems" "error"
        return 1
    fi

    # Use apt if available (handles dependencies automatically)
    if command -v apt &>/dev/null; then
        message "github-release" "Installing DEB package with apt..." "info"

        if ! sudo apt install -y "${deb_file}"; then
            message "github-release" "Failed to install DEB package" "error"
            return 1
        fi
    # Fall back to dpkg + apt-get if apt is not available
    elif command -v apt-get &>/dev/null && command -v dpkg &>/dev/null; then
        message "github-release" "Installing DEB package with dpkg..." "info"

        if ! sudo dpkg -i "${deb_file}"; then
            message "github-release" "Fixing dependencies with apt-get..." "warn"

            if ! sudo apt-get install -f -y; then
                message "github-release" "Failed to fix dependencies" "error"
                return 1
            fi
        fi
    # Last resort: dpkg only (no dependency resolution)
    elif command -v dpkg &>/dev/null; then
        message "github-release" "Installing DEB package with dpkg (no dependency resolution available)..." "warn"

        if ! sudo dpkg -i "${deb_file}"; then
            message "github-release" "Failed to install DEB package" "error"
            message "github-release" "You may need to manually resolve dependencies" "notice"
            return 1
        fi
    else
        message "github-release" "No package manager found - .deb files are only supported on Debian-based systems" "error"
        return 1
    fi

    return 0
}

# Extract archive based on extension
_github_release_extract() {
    local archive_file=$1
    local archive_ext=$2
    local extract_dir=$3
    local binary_name=$4

    case "${archive_ext}" in
    tar.gz | tgz)
        _github_release_extract_tar_gz "${archive_file}" "${extract_dir}"
        ;;
    tar.xz)
        _github_release_extract_tar_xz "${archive_file}" "${extract_dir}"
        ;;
    tar.bz2)
        _github_release_extract_tar_bz2 "${archive_file}" "${extract_dir}"
        ;;
    zip)
        _github_release_extract_zip "${archive_file}" "${extract_dir}"
        ;;
    dmg)
        _github_release_extract_dmg "${archive_file}" "${extract_dir}"
        return $?
        ;;
    deb)
        _github_release_extract_deb "${archive_file}" "${extract_dir}"
        return $?
        ;;
    gz)
        gunzip -c "${archive_file}" >"${extract_dir}/${binary_name}"
        ;;
    "")
        # No extraction needed, just rename the file
        mv "${archive_file}" "${extract_dir}/${binary_name}"
        ;;
    *)
        message "github-release" "Unsupported archive type: ${archive_ext}" "error"
        return 1
        ;;
    esac

    return 0
}

# Install binary to the installation directory
_github_release_install_binary() {
    local temp_dir=$1
    local binary_name=$2
    local install_dir=$3

    local binary_path="${temp_dir}/${binary_name}"

    # If not found at top level, search subdirectories
    if [[ ! -f "${binary_path}" ]]; then
        binary_path=$(find "${temp_dir}" -name "${binary_name}" -type f | head -n 1)
    fi

    if [[ -z "${binary_path}" || ! -f "${binary_path}" ]]; then
        message "github-release" "Binary ${binary_name} not found in archive" "error"
        return 1
    fi

    chmod +x "${binary_path}"
    mv "${binary_path}" "${install_dir}/"

    return 0
}

# Build download URL for the release
_github_release_build_url() {
    local repo=$1
    local version=$2
    local release_name
    release_name=$(eval echo "$3")
    local archive_ext=$4

    if [ -n "$archive_ext" ]; then
        echo "https://github.com/${repo}/releases/download/${version}/${release_name}.${archive_ext}"
    else
        echo "https://github.com/${repo}/releases/download/${version}/${release_name}"
    fi
}

# Save version info for installed binary
_github_release_save_version() {
    local binary_name=$1
    local version=$2

    local version_dir="${HOME}/.local/state/dotfiles.lib/versions"
    mkdir -p "${version_dir}"

    echo "${version}" >"${version_dir}/${binary_name}.version"
}

# Get installed version of binary
_github_release_get_installed_version() {
    local binary_name=$1

    local version_file="${HOME}/.local/state/dotfiles.lib/versions/${binary_name}.version"

    if [[ -f "${version_file}" ]]; then
        cat "${version_file}"
    fi
}

# Install binary from GitHub releases
require_github_release() {
    local repo=${1:?"GitHub repo (owner/name) is required"}
    local binary_name
    binary_name=$(eval echo "${2:?'binary name is required'}")
    local release_name=${3:?'release name is required (e.g., clash-aarch64-apple-darwin)'}
    local archive_ext=${4:-""}

    # Airgapped escape hatch: when OFFLINE=1 is set, hosts that cannot
    # reach github.com (e.g. an Iran-only egress) can still run scripts
    # that depend on require_github_release. We log a skip and return 0
    # so the calling script's framework treats the dependency as
    # "satisfied (best-effort)" rather than failing the run.
    if [[ "${OFFLINE:-0}" == "1" ]]; then
        running "require" " github-release ${repo} ${binary_name} (skipped: OFFLINE=1)"
        return 0
    fi

    local install_dir="${HOME}/.local/bin"
    mkdir -p "${install_dir}"

    # Get latest version first
    local latest_version
    if ! latest_version=$(_github_release_get_latest_version "${repo}"); then
        return 1
    fi

    # Check installed version (works for all installation types)
    local installed_version
    installed_version=$(_github_release_get_installed_version "${binary_name}")

    if [[ -n "${installed_version}" ]]; then
        # If versions match, skip installation
        if [[ "${installed_version}" == "${latest_version}" ]]; then
            running "require" " github-release ${repo} ${installed_version} (up to date)"
            return 0
        # If versions differ, upgrade
        else
            message "github-release" "Upgrading ${binary_name} from ${installed_version} to ${latest_version}" "info"
        fi
    elif [[ -f "${install_dir}/${binary_name}" ]]; then
        # Binary exists but no version info - reinstall
        message "github-release" "No version info found for ${binary_name}, reinstalling" "info"
    fi

    action "require" " github-release ${repo}"

    message "github-release" "Installing version ${latest_version}" "info"

    local download_url
    download_url=$(_github_release_build_url "${repo}" "${latest_version}" "${release_name}" "${archive_ext}")

    local temp_dir
    temp_dir=$(mktemp -d)
    local temp_file="${temp_dir}/archive.${archive_ext}"

    if ! _github_release_download "${download_url}" "${temp_file}"; then
        rm -rf "${temp_dir}"
        return 1
    fi

    if ! _github_release_extract "${temp_file}" "${archive_ext}" "${temp_dir}" "${binary_name}"; then
        rm -rf "${temp_dir}"
        return 1
    fi

    if [[ "${archive_ext}" != "dmg" && "${archive_ext}" != "deb" ]]; then
        if ! _github_release_install_binary "${temp_dir}" "${binary_name}" "${install_dir}"; then
            rm -rf "${temp_dir}"
            return 1
        fi
    fi

    rm -rf "${temp_dir}"

    # Save version info after successful installation
    _github_release_save_version "${binary_name}" "${latest_version}"

    message "github-release" "Successfully installed ${binary_name} ${latest_version} to ${install_dir}" "success"

    if ! echo "${PATH}" | grep -q "${install_dir}"; then
        message "github-release" "${install_dir} is not in your PATH" "warn"
        message "github-release" "Add 'export PATH=\"\$PATH:${install_dir}\"' to your shell config" "notice"
    fi

    return 0
}
