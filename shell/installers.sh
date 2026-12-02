#!/usr/bin/env bash
# shell/installers.sh — workbench-shell
# install-oh-my-posh, install-starship, install-oh-my-zsh, install-zsh,
# install-zsh-default-shell, install-zsh-plugins, install-direnv,
# install-fzf, install-neovim, install-zoxide, install-fd, install-bat,
# install-ripgrep, install-btop, install-tmux, install-dig, install-lsof and
# their per-distro helpers. Ported from
# workbench-precursor's lazy/installers-prompt.sh and the direnv/fzf/neovim
# slice of lazy/installers-dev.sh (that file split five ways across Wave C
# modules, per the module map's own §7 call-out).
#
# WORKBENCH_OS/WORKBENCH_DISTRO/WORKBENCH_SHELL are workbench-core Core API
# facts (contracts/core-api.md), replacing the precursor's DOTFILES_OS/
# DOTFILES_DISTRO/DOTFILES_SHELL. _download_file_robust/_str_lower come from
# workbench-core's Core API (lib/core/installers-common.sh, lib/core/functions.sh),
# as do _wb_gh_release_asset_url (Core API 1.8, workbench-core D90),
# _wb_gh_asset_digest and _wb_fetch_verified.

# _shell_brew_missing — the stop message for a macOS install
# that needs Homebrew. `wb tools install brew` comes from workbench-distro
# (workbench-core D134), so it is named only on a host that has it; anywhere
# else the message links Homebrew. workbench_tools_lookup is core's own tool
# registry lookup, and is absent when this file is sourced outside `wb tools`.
_shell_brew_missing() {
    if command -v workbench_tools_lookup &>/dev/null && workbench_tools_lookup brew &>/dev/null; then
        log_error "brew is required on macOS. Install it with: wb tools install brew"
    else
        log_error "brew is required on macOS. Install Homebrew from https://brew.sh, then run this again."
    fi
}

# ── Oh-My-Posh install ────────────────────────────────────────────────────────

_omp-install-linux() {
    if command -v oh-my-posh &>/dev/null; then
        if oh-my-posh upgrade; then
            log_info "oh-my-posh updated successfully"
            return 0
        else
            log_error "oh-my-posh update failed. Check your installation or try updating manually."
            return 1
        fi
    fi

    local tmp_script
    if ! tmp_script="$(mktemp)"; then
        log_error "oh-my-posh: mktemp failed — cannot create a temp file for the install script"
        return 1
    fi
    local dl_rc=0
    if command -v curl &>/dev/null; then
        _download_file_robust "https://ohmyposh.dev/install.sh" "${tmp_script}" || dl_rc=1
    elif command -v wget &>/dev/null; then
        wget -qO "${tmp_script}" https://ohmyposh.dev/install.sh || dl_rc=1
    else
        log_error "curl or wget required to install oh-my-posh"
        rm -f "${tmp_script}"
        return 1
    fi

    if [[ "${dl_rc}" -ne 0 || ! -s "${tmp_script}" ]]; then
        log_error "oh-my-posh: install script download failed or was empty"
        rm -f "${tmp_script}"
        return 1
    fi

    bash "${tmp_script}"
    local rc=$?
    rm -f "${tmp_script}"
    return "${rc}"
}

_omp-install-macos() {
    if command -v oh-my-posh &>/dev/null && command -v brew &>/dev/null; then
        if brew update && brew upgrade oh-my-posh; then
            log_info "oh-my-posh updated successfully via Homebrew"
            return 0
        elif oh-my-posh upgrade; then
            log_info "oh-my-posh updated successfully via built-in updater"
            return 0
        else
            log_error "oh-my-posh update failed. Check your installation or try updating manually."
            return 1
        fi
    fi

    if command -v brew &>/dev/null; then
        brew install jandedobbeleer/oh-my-posh/oh-my-posh
    else
        _omp-install-linux
    fi
}

install-oh-my-posh() {
    case "${WORKBENCH_OS}" in
        Linux) _omp-install-linux ;;
        Mac)   _omp-install-macos ;;
        *)     log_error "Unsupported OS for oh-my-posh install"; return 1 ;;
    esac
}

installed-oh-my-posh() {
    command -v oh-my-posh &>/dev/null
}

# ── starship install/update ─────────────────────────────────────────────────

_starship-install-linux() {
    local install_dir="${HOME}/.local/bin"
    mkdir -p "${install_dir}"
    # The official script overwrites the binary in place, so this call
    # serves as both the initial install and subsequent updates.
    local tmp_script
    if ! tmp_script="$(mktemp)"; then
        log_error "starship: mktemp failed — cannot create a temp file for the install script"
        return 1
    fi
    if ! _download_file_robust "https://starship.rs/install.sh" "${tmp_script}" || [[ ! -s "${tmp_script}" ]]; then
        log_error "starship: install script download failed or was empty"
        rm -f "${tmp_script}"
        return 1
    fi

    if sh "${tmp_script}" -y -b "${install_dir}"; then
        log_info "starship installed/updated in ${install_dir}"
    else
        log_error "starship install/update failed. Check your installation or try updating manually."
        rm -f "${tmp_script}"
        return 1
    fi
    rm -f "${tmp_script}"
}

_starship-install-macos() {
    if command -v starship &>/dev/null; then
        brew upgrade starship
    else
        brew install starship
    fi
}

install-starship() {
    case "${WORKBENCH_OS}" in
        Linux) _starship-install-linux ;;
        Mac)   _starship-install-macos ;;
        *)     log_error "Unsupported OS for starship install"; return 1 ;;
    esac
}

installed-starship() {
    command -v starship &>/dev/null
}

# ── oh-my-zsh install ─────────────────────────────────────────────────────────

# Same directory shell/omz.sh exports as ZSH and sources oh-my-zsh.sh from.
_omz_dir() { printf '%s' "${HOME}/.oh-my-zsh"; }

install-oh-my-zsh() {
    local zsh_dir; zsh_dir="$(_omz_dir)"
    if [[ -f "${zsh_dir}/oh-my-zsh.sh" ]]; then
        command -v zsh &>/dev/null || { log_error "oh-my-zsh: zsh is required to update it"; return 1; }
        if ZSH="${zsh_dir}" zsh -f "${zsh_dir}/tools/upgrade.sh"; then
            log_info "oh-my-zsh updated successfully"
            return 0
        fi
        log_error "oh-my-zsh update failed. Check ${zsh_dir} or update it by hand."
        return 1
    fi

    local install_url="https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh"
    local tmp_script
    if ! tmp_script="$(mktemp)"; then
        log_error "oh-my-zsh: mktemp failed — cannot create a temp file for the install script"
        return 1
    fi

    # Downloaded to a file and run from there, not run straight off the
    # network through a command-substitution shell wrapper — a failed
    # download (network error, an HTTP error page) is caught before
    # anything runs, instead of sh trying to interpret whatever came back
    # (security review M3).
    local dl_rc=0
    if command -v curl &>/dev/null; then
        _download_file_robust "${install_url}" "${tmp_script}" || dl_rc=$?
    elif command -v wget &>/dev/null; then
        wget -q -O "${tmp_script}" "${install_url}" || dl_rc=$?
    elif command -v fetch &>/dev/null; then
        fetch -o "${tmp_script}" "${install_url}" || dl_rc=$?
    else
        log_error "curl or wget required to install oh-my-zsh"
        rm -f "${tmp_script}"
        return 1
    fi

    # A nonzero download exit code catches a truncated/interrupted transfer
    # that the size check alone would miss (a partial file is still
    # non-empty) — matching _omp-install-linux and _starship-install-linux
    # above.
    if [[ "${dl_rc}" -ne 0 ]] || [[ ! -s "${tmp_script}" ]]; then
        log_error "oh-my-zsh: install script download failed or was empty"
        rm -f "${tmp_script}"
        return 1
    fi

    # Unattended, and never touching ~/.zshrc: workbench's loader stub lives
    # there, and shell/omz.sh loads oh-my-zsh itself. No login-shell change
    # (wb tools install zsh-default-shell does that) and no `exec zsh` at the
    # end, which ended a `wb tools install all` run.
    ZSH="${zsh_dir}" KEEP_ZSHRC=yes RUNZSH=no CHSH=no \
        sh "${tmp_script}" --unattended --keep-zshrc
    local rc=$?
    rm -f "${tmp_script}"
    return ${rc}
}

# The install directory, not the omz command: omz is a zsh function, and wb
# runs this predicate in bash, where it never exists. Same check
# install-oh-my-zsh uses to choose between updating and installing.
installed-oh-my-zsh() {
    [[ -f "$(_omz_dir)/oh-my-zsh.sh" ]]
}

# ── zsh install ───────────────────────────────────────────────────────────────

_zsh-install-dnf() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    log_info "Installing zsh via dnf..."
    ${elevation_cmd} dnf install -y zsh
}

_zsh-install-apt() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    log_info "Installing zsh via apt..."
    ${elevation_cmd} apt-get update && ${elevation_cmd} apt-get install -y zsh
}

_zsh-install-zypper() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    log_info "Installing zsh via zypper..."
    ${elevation_cmd} zypper install -y zsh
}

_zsh-install-pacman() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    log_info "Installing zsh via pacman..."
    ${elevation_cmd} pacman -S --noconfirm zsh
}

_zsh-install-brew() {
    log_info "Installing zsh via brew..."
    brew install zsh
}

install-zsh() {
    if command -v zsh &>/dev/null; then
        log_info "zsh is already installed ($(zsh --version))"
        return 0
    fi

    case "${WORKBENCH_DISTRO}" in
        rhel)   _zsh-install-dnf    ;;
        debian) _zsh-install-apt    ;;
        suse)   _zsh-install-zypper ;;
        arch)   _zsh-install-pacman ;;
        *)
            if [[ "${WORKBENCH_OS}" == "Mac" ]]; then
                _zsh-install-brew
            else
                log_error "zsh: unsupported distro '${WORKBENCH_DISTRO}' — install zsh manually"
                return 1
            fi
            ;;
    esac || return 1

    log_info "zsh installed. To set as your default shell, run: wb tools install zsh-default-shell"
}

installed-zsh() {
    command -v zsh &>/dev/null
}

# _zsh_login_shell
# The account's login shell as the system records it — what chsh changes.
# Not ${SHELL}: that is set when the desktop session starts and keeps the
# old value until the next login, so checking it made a completed chsh look
# undone and re-ran chsh (workbench-core D107). Same lookup as core's
# _wb_login_shell, kept here so this module needs no newer Core API.
_zsh_login_shell() {
    local user login_shell=""
    user="$(id -un)" || return 1
    if [[ "$(uname -s)" == "Darwin" ]]; then
        login_shell="$(dscl . -read "/Users/${user}" UserShell 2>/dev/null | awk '{ print $2 }')"
    elif command -v getent &>/dev/null; then
        login_shell="$(getent passwd "${user}" 2>/dev/null | cut -d: -f7)"
    else
        login_shell="$(awk -F: -v u="${user}" '$1 == u { print $7 }' /etc/passwd 2>/dev/null)"
    fi
    [[ -n "${login_shell}" ]] || return 1
    printf '%s\n' "${login_shell}"
}

# _zsh_is_login_shell
# True when the account's login shell is a zsh. Compared by basename:
# merged-/usr systems list both /bin/zsh and /usr/bin/zsh, and chsh may
# have recorded either.
_zsh_is_login_shell() {
    local login_shell
    login_shell="$(_zsh_login_shell)" || return 1
    [[ "${login_shell##*/}" == "zsh" ]]
}

install-zsh-default-shell() {
    if ! command -v zsh &>/dev/null; then
        log_error "zsh is not installed — run 'wb tools install zsh' first"
        return 1
    fi

    if _zsh_is_login_shell; then
        log_info "zsh is already your login shell"
        if [[ "${SHELL##*/}" != "zsh" ]]; then
            log_info "This session started before the change — log out of your desktop session and back in to start using it."
        fi
        return 0
    fi

    local zsh_path; zsh_path="$(command -v zsh)"

    # Ensure zsh is in /etc/shells (required for chsh)
    if ! grep -qxF "${zsh_path}" /etc/shells 2>/dev/null; then
        log_info "Adding ${zsh_path} to /etc/shells..."
        local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
        echo "${zsh_path}" | ${elevation_cmd} tee -a /etc/shells >/dev/null
    fi

    log_info "Changing your login shell to ${zsh_path}..."
    if ! chsh -s "${zsh_path}"; then
        log_error "chsh failed — your login shell is unchanged"
        return 1
    fi
    log_info "Login shell changed to ${zsh_path}. Log out of your desktop session and back in to start using it — closing and reopening a terminal isn't enough."
}

# Not "is zsh installed" — install-zsh-default-shell is a system-config
# action (chsh), not a package install. Mirrors its own idempotency check:
# is zsh both present AND the account's login shell (as recorded by the
# system, not ${SHELL} — workbench-core D107).
installed-zsh-default-shell() {
    command -v zsh &>/dev/null || return 1
    _zsh_is_login_shell
}

# ── zsh plugin install ────────────────────────────────────────────────────────
# Installs zsh-autosuggestions and zsh-syntax-highlighting.
# Delivery method, in priority order:
#   1. Distro package manager    — system packages where available
#   2. Standalone git clone      — fallback to
#                                  ${XDG_DATA_HOME:-~/.local/share}/zsh/plugins/

# _zsh_plugin_path <plugin>
# Sets _zsh_plugin_path_result to the first <plugin>.zsh that exists, in
# the order shell/zsh-plugins.sh sources from, or returns 1. A copy of
# shell/zsh-plugins.sh's _zsh_plugin_path (that file is zsh-only and
# returns before defining anything in bash, where wb tools runs this one):
# change both together.
_zsh_plugin_path() {
    local _p="$1" _f
    _zsh_plugin_path_result=""
    for _f in "${HOME}/.zsh/${_p}/${_p}.zsh" \
              "${XDG_DATA_HOME:-${HOME}/.local/share}/zsh/plugins/${_p}/${_p}.zsh" \
              "/usr/share/${_p}/${_p}.zsh" \
              "/usr/share/zsh/plugins/${_p}/${_p}.zsh" \
              "${HOMEBREW_PREFIX:-/opt/homebrew}/share/${_p}/${_p}.zsh" \
              "/usr/local/share/${_p}/${_p}.zsh" \
              "${HOME}/.oh-my-zsh/custom/plugins/${_p}/${_p}.plugin.zsh"; do
        if [[ -f "${_f}" ]]; then
            _zsh_plugin_path_result="${_f}"
            return 0
        fi
    done
    return 1
}

_zsh-plugins-install-packages-dnf() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    ${elevation_cmd} dnf install -y zsh-autosuggestions zsh-syntax-highlighting
}

_zsh-plugins-install-packages-apt() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    ${elevation_cmd} apt-get update && \
        ${elevation_cmd} apt-get install -y zsh-autosuggestions zsh-syntax-highlighting
}

_zsh-plugins-install-packages-zypper() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    ${elevation_cmd} zypper install -y zsh-autosuggestions zsh-syntax-highlighting
}

_zsh-plugins-install-packages-pacman() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    ${elevation_cmd} pacman -S --noconfirm zsh-autosuggestions zsh-syntax-highlighting
}

_zsh-plugins-install-packages-brew() {
    brew install zsh-autosuggestions zsh-syntax-highlighting
}

_zsh-plugins-install-standalone() {
    local plugin_dir="${XDG_DATA_HOME:-${HOME}/.local/share}/zsh/plugins"
    mkdir -p "${plugin_dir}"

    log_info "Installing zsh plugins to ${plugin_dir}..."

    if [[ ! -d "${plugin_dir}/zsh-autosuggestions" ]]; then
        if git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions \
            "${plugin_dir}/zsh-autosuggestions"; then
            log_info "zsh-autosuggestions cloned"
        else
            log_error "Failed to clone zsh-autosuggestions"
            return 1
        fi
    else
        log_info "zsh-autosuggestions already present"
    fi

    if [[ ! -d "${plugin_dir}/zsh-syntax-highlighting" ]]; then
        if git clone --depth=1 https://github.com/zsh-users/zsh-syntax-highlighting \
            "${plugin_dir}/zsh-syntax-highlighting"; then
            log_info "zsh-syntax-highlighting cloned"
        else
            log_error "Failed to clone zsh-syntax-highlighting"
            return 1
        fi
    else
        log_info "zsh-syntax-highlighting already present"
    fi

    log_info "Plugins installed. Reload your shell to activate."
}

# No "must be run from zsh" check: wb tools always runs installers in bash
# (WORKBENCH_SHELL=bash), so it could never pass.
install-zsh-plugins() {
    if ! command -v zsh &>/dev/null; then
        log_error "zsh-plugins: zsh not found — run 'wb tools install zsh' first"
        return 1
    fi

    local _pkg_installed=false
    case "${WORKBENCH_DISTRO}" in
        rhel)   _zsh-plugins-install-packages-dnf    && _pkg_installed=true ;;
        debian) _zsh-plugins-install-packages-apt    && _pkg_installed=true ;;
        suse)   _zsh-plugins-install-packages-zypper && _pkg_installed=true ;;
        arch)   _zsh-plugins-install-packages-pacman && _pkg_installed=true ;;
        *)
            if [[ "${WORKBENCH_OS}" == "Mac" ]]; then
                _zsh-plugins-install-packages-brew && _pkg_installed=true
            fi
            ;;
    esac

    if [[ "${_pkg_installed}" == "true" ]]; then
        log_info "Plugins installed via package manager. Reload your shell to activate."
        return 0
    fi

    log_info "Package manager install unavailable — falling back to git clone..."
    _zsh-plugins-install-standalone
}

# Both plugins resolve through the same path list shell/zsh-plugins.sh
# sources from — so "installed" means "a new zsh will load them".
installed-zsh-plugins() {
    _zsh_plugin_path zsh-autosuggestions && _zsh_plugin_path zsh-syntax-highlighting
}

# ── direnv install ────────────────────────────────────────────────────────────

_direnv-install-rhel() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    ${elevation_cmd} dnf install -y direnv
}

_direnv-install-debian() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    ${elevation_cmd} apt-get update && ${elevation_cmd} apt-get install -y direnv
}

_direnv-install-suse() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    ${elevation_cmd} zypper install -y direnv
}

_direnv-install-arch() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    ${elevation_cmd} pacman -S --noconfirm direnv
}

_direnv-install-mac() {
    command -v brew &>/dev/null || { _shell_brew_missing; return 1; }
    if command -v direnv &>/dev/null; then brew upgrade direnv; else brew install direnv; fi
}

# Distro-independent fallback: official install script → ~/.local/bin
_direnv-install-script() {
    log_info "Falling back to the official direnv install script..."
    command -v curl &>/dev/null || { log_error "curl is required for the fallback install"; return 1; }
    mkdir -p "${HOME}/.local/bin"

    local tmp_script
    if ! tmp_script="$(mktemp)"; then
        log_error "direnv: mktemp failed — cannot create a temp file for the install script"
        return 1
    fi
    if ! _download_file_robust "https://direnv.net/install.sh" "${tmp_script}" || [[ ! -s "${tmp_script}" ]]; then
        log_error "direnv: install script download failed or was empty"
        rm -f "${tmp_script}"
        return 1
    fi
    bin_path="${HOME}/.local/bin" bash "${tmp_script}"
    rm -f "${tmp_script}"

    [[ ":${PATH}:" != *":${HOME}/.local/bin:"* ]] \
        && log_warn "${HOME}/.local/bin is not on PATH — add it in ~/.config/workbench/local/settings.sh"
}

install-direnv() {
    log_info "Installing or updating direnv..."

    case "${WORKBENCH_OS}" in
        Mac)
            _direnv-install-mac
            ;;
        Linux)
            local ok=1
            case "${WORKBENCH_DISTRO}" in
                rhel)   _direnv-install-rhel   && ok=0 ;;
                debian) _direnv-install-debian && ok=0 ;;
                suse)   _direnv-install-suse   && ok=0 ;;
                arch)   _direnv-install-arch   && ok=0 ;;
                *)      log_warn "Unknown distro (${WORKBENCH_DISTRO}) — using install script" ;;
            esac
            [[ "${ok}" -ne 0 ]] && { _direnv-install-script || return 1; }
            ;;
        *)
            log_error "Unsupported OS for direnv install"; return 1
            ;;
    esac

    if command -v direnv &>/dev/null; then
        log_info "direnv installed: $(direnv version 2>/dev/null)"
        # wb tools runs in its own process, so nothing here can hook direnv
        # into your shell; shell/direnv.sh does that when a shell starts.
        echo
        log_info "Start a new shell to activate direnv's hook."
        echo
        echo "  Allow a project's .envrc with:"
        echo "    direnv allow"
    else
        log_warn "direnv not found in PATH after install. Restart your shell or check ~/.local/bin."
    fi
}

installed-direnv() {
    command -v direnv &>/dev/null
}

# ── fzf install ───────────────────────────────────────────────────────────────

_fzf-install-rhel() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    if command -v dnf &>/dev/null; then
        # fzf is in EPEL on RHEL 8, base repos on RHEL 9+ and Fedora
        ${elevation_cmd} dnf install -y fzf
    elif command -v yum &>/dev/null; then
        ${elevation_cmd} yum install -y epel-release 2>/dev/null || true
        ${elevation_cmd} yum install -y fzf
    else
        log_error "Neither dnf nor yum found"; return 1
    fi
}

_fzf-install-debian() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    ${elevation_cmd} apt-get update
    ${elevation_cmd} apt-get install -y fzf
}

_fzf-install-suse() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    ${elevation_cmd} zypper install -y fzf
}

_fzf-install-arch() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    ${elevation_cmd} pacman -S --noconfirm fzf
}

_fzf-install-mac() {
    command -v brew &>/dev/null || { _shell_brew_missing; return 1; }
    if command -v fzf &>/dev/null; then brew upgrade fzf; else brew install fzf; fi
}

# Binary fallback — latest GitHub release → ~/.local/bin. The tarball is
# checked against the SHA-256 GitHub publishes for it before it's unpacked;
# no published digest, no install.
_fzf-install-binary() {
    log_info "fzf: falling back to binary install from GitHub releases..."
    command -v curl &>/dev/null || { log_error "curl is required"; return 1; }
    command -v tar  &>/dev/null || { log_error "tar is required";  return 1; }

    local api_response ver arch url asset tmp_dir
    if ! api_response="$(curl -fsSL https://api.github.com/repos/junegunn/fzf/releases/latest)"; then
        log_error "fzf: GitHub API request failed (rate limit or network)"
        return 1
    fi
    ver="$(printf '%s' "${api_response}" | grep '"tag_name":' \
        | sed -E 's/.*"tag_name": *"v?([^"]+)".*/\1/' | head -1)"
    [[ -z "${ver}" ]] && { log_error "fzf: could not determine latest version"; return 1; }

    case "${WORKBENCH_ARCH}" in
        x86_64)        arch="amd64" ;;
        aarch64|arm64) arch="arm64" ;;
        *) log_error "fzf: unsupported architecture ${WORKBENCH_ARCH}"; return 1 ;;
    esac

    asset="fzf-${ver}-linux_${arch}.tar.gz"
    url="$(_wb_gh_release_asset_url "${api_response}" "fzf-${ver}-linux_${arch}\.tar\.gz")"
    [[ -z "${url}" ]] && { log_error "fzf: no matching asset for ${asset}"; return 1; }
    local digest; digest="$(_wb_gh_asset_digest "${api_response}" "${url}")"
    if [[ -z "${digest}" ]]; then
        log_error "fzf: no published SHA-256 for ${asset} — refusing to install"
        return 1
    fi

    tmp_dir="$(mktemp -d)" || { log_error "fzf: mktemp failed"; return 1; }
    _wb_fetch_verified "${url}" "${tmp_dir}/${asset}" "${digest}" || { rm -rf "${tmp_dir}"; return 1; }
    if ! tar -xzf "${tmp_dir}/${asset}" -C "${tmp_dir}"; then
        log_error "fzf: extraction failed"
        rm -rf "${tmp_dir}"
        return 1
    fi
    mkdir -p "${HOME}/.local/bin"
    install -m 755 "${tmp_dir}/fzf" "${HOME}/.local/bin/fzf" || { rm -rf "${tmp_dir}"; return 1; }
    rm -rf "${tmp_dir}"
    log_info "fzf ${ver} installed to ~/.local/bin/fzf"
}

# Lowest fzf that supports `fzf --bash` / `fzf --zsh` (added in 0.48.0).
# A function rather than a top-level variable so it does not depend on
# when this file happens to be sourced.
_fzf-min-version() {
    printf '%s\n' "0.48.0"
}

# _fzf-installed-version
# Prints X.Y.Z of the fzf first on PATH, or nothing if there is none or the
# output cannot be parsed. "0.44.1 (debian)" -> "0.44.1"; "0.48.0-dev" -> "0.48.0".
_fzf-installed-version() {
    local raw
    raw="$(fzf --version 2>/dev/null)" || return 1
    raw="${raw%% *}"
    raw="${raw%%-*}"
    [[ -n "${raw}" ]] || return 1
    printf '%s\n' "${raw}"
}

# _fzf-version-ge <have> <need>
# True when <have> >= <need>, compared segment by segment as numbers
# (0.9.0 is below 0.48.0). A missing segment counts as 0. Empty or
# non-numeric <have> is "not satisfied". workbench-core's _wb_semver_cmp is
# not Core API, so the comparison lives here.
_fzf-version-ge() {
    local have="$1" need="$2"
    case "${have}" in
        ""|.*|*.|*..*|*[!0-9.]*) return 1 ;;
    esac

    # Peel one segment per pass with parameter expansion rather than
    # splitting into an array: bash and zsh disagree on `read -a` and on
    # array indexing, and this must behave the same in both.
    local have_rest="${have}" need_rest="${need}" have_part need_part pass
    # shellcheck disable=SC2034 # pass only counts the three segments
    for pass in 1 2 3; do
        have_part="${have_rest%%.*}"
        need_part="${need_rest%%.*}"
        if [[ "${have_rest}" == *.* ]]; then have_rest="${have_rest#*.}"; else have_rest=""; fi
        if [[ "${need_rest}" == *.* ]]; then need_rest="${need_rest#*.}"; else need_rest=""; fi
        have_part="${have_part:-0}"
        need_part="${need_part:-0}"
        # 10# keeps a segment such as 08 from being read as octal.
        if [[ "$((10#${have_part}))" -gt "$((10#${need_part}))" ]]; then
            return 0
        elif [[ "$((10#${have_part}))" -lt "$((10#${need_part}))" ]]; then
            return 1
        fi
    done
    return 0
}

install-fzf() {
    log_info "Installing or updating fzf..."

    case "${WORKBENCH_OS}" in
        Mac) _fzf-install-mac; return $? ;;
        Linux) ;;
        *) log_error "Unsupported OS for fzf install"; return 1 ;;
    esac

    local ok=1 min_version
    min_version="$(_fzf-min-version)"

    if [[ "$(command -v fzf 2>/dev/null)" == "${HOME}/.local/bin/fzf" ]]; then
        # The active fzf is one this function placed from the upstream
        # release. The distro package cannot upgrade it, so refresh it the
        # same way (leaves ok=1 -> binary path below).
        log_info "fzf: active install is ~/.local/bin/fzf — refreshing it from the upstream release"
    else
        case "${WORKBENCH_DISTRO}" in
            rhel)   _fzf-install-rhel   && ok=0 ;;
            debian) _fzf-install-debian && ok=0 ;;
            suse)   _fzf-install-suse   && ok=0 ;;
            arch)   _fzf-install-arch   && ok=0 ;;
            *)      log_warn "fzf: unknown distro (${WORKBENCH_DISTRO}) — trying binary install" ;;
        esac

        # Distro install succeeded but the package is too old for shell
        # integration: treat it the same as a failed distro install.
        if [[ "${ok}" -eq 0 ]] && ! _fzf-version-ge "$(_fzf-installed-version)" "${min_version}"; then
            log_warn "fzf: distro package $(_fzf-installed-version) is older than ${min_version}, which shell integration needs — installing the upstream release to ~/.local/bin"
            ok=1
        fi
    fi

    [[ "${ok}" -ne 0 ]] && { _fzf-install-binary || return 1; }

    if ! command -v fzf &>/dev/null; then
        log_warn "fzf not on PATH after install — check ~/.local/bin is in PATH"
        return 1
    fi
    if ! _fzf-version-ge "$(_fzf-installed-version)" "${min_version}"; then
        log_warn "fzf: $(_fzf-installed-version) is first on PATH but older than ${min_version} — run 'type -a fzf'; ~/.local/bin must come before the distro directory in PATH (open a new login shell if ~/.local/bin was just created)"
        return 1
    fi
    log_info "fzf installed: $(fzf --version)"
}

installed-fzf() {
    command -v fzf &>/dev/null
}

# ── Neovim install ────────────────────────────────────────────────────────────
#
# Always installs from upstream GitHub release tarballs, on every platform —
# including macOS (no Homebrew path). This is deliberate: distro packages lag
# badly on Debian/Ubuntu, and a single install path across every platform is
# far easier to reason about than a version-floor matrix with per-distro
# sticky method tracking.
#
# Config is not this function's concern — workbench-shell doesn't ship a
# neovim config; use your own separately-tracked nvim-config repo if you
# have one.

# _neovim_latest_tag <api_response_json>
# Extracts the release tag from an already-fetched API response (reusing the
# response install-neovim also needs for asset resolution, rather than a
# second API call). On failure (rate limit, network) logs and returns non-zero
# instead of guessing a version.
_neovim_latest_tag() {
    local api_response="$1" tag
    tag="$(printf '%s' "${api_response}" | grep '"tag_name":' \
        | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/' | head -1)"
    if [[ -z "${tag}" ]]; then
        log_error "neovim: could not determine latest version (GitHub API rate limit?)"
        return 1
    fi
    printf '%s' "${tag}"
}

# _neovim_asset_name — maps uname -s / uname -m to the release asset filename.
# Returns non-zero on an unsupported platform so callers bail early.
_neovim_asset_name() {
    local kernel machine
    kernel="$(uname -s)"
    machine="$(uname -m)"
    case "${kernel}" in
        Linux)
            case "${machine}" in
                x86_64)        printf 'nvim-linux-x86_64.tar.gz' ;;
                aarch64|arm64) printf 'nvim-linux-arm64.tar.gz' ;;
                *) log_error "neovim: unsupported architecture: ${machine}"; return 1 ;;
            esac
            ;;
        Darwin)
            case "${machine}" in
                x86_64) printf 'nvim-macos-x86_64.tar.gz' ;;
                arm64)  printf 'nvim-macos-arm64.tar.gz' ;;
                *) log_error "neovim: unsupported architecture: ${machine}"; return 1 ;;
            esac
            ;;
        *) log_error "neovim: unsupported platform: ${kernel}"; return 1 ;;
    esac
}

# Cleanup case 1: a real file (not a symlink) already at ~/.local/bin/nvim —
# a stale wrapper script from a previous manual/other install. Backed up
# either way, not silently overwritten.
_neovim_cleanup_wrapper_script() {
    local nvim_bin="${HOME}/.local/bin/nvim"
    [[ -e "${nvim_bin}" && ! -L "${nvim_bin}" ]] || return 0

    log_info "Found an existing non-symlink file at ${nvim_bin}"
    local backup="${nvim_bin}.pre-workbench.bak"
    command mv "${nvim_bin}" "${backup}"
    log_info "Backed up to ${backup}"
}

# Cleanup case 2: a stale ~/.local/share/nvim/nvim.appimage from a previous
# AppImage-based install.
#
# ~/.local/share/nvim is Neovim's XDG *DATA* directory — it holds the
# plugin tree and site files. REMOVE THE FILE ONLY. Removing the DIRECTORY
# would destroy the plugin install. This is the single most dangerous line
# in this file.
_neovim_cleanup_appimage_file() {
    local appimage="${HOME}/.local/share/nvim/nvim.appimage"
    [[ -f "${appimage}" ]] || return 0
    log_info "Removing stale appimage file: ${appimage} (leaving the rest of ~/.local/share/nvim untouched)"
    rm -f "${appimage}"
}

# Cleanup case 3: a package-manager-managed Neovim. Detected via the package
# database, not `command -v` — `command -v` would also match our own tarball
# install once it's on PATH. ~/.local/bin is prepended to PATH ahead of any
# distro package, so the tarball binary wins regardless of whether the
# packaged copy is removed — removal here is hygiene, not necessity. Never
# removed without an explicit yes.
# _neovim_package_dependents
# Prints, space separated, the installed packages that need the packaged
# Neovim. Nothing is printed when none do, or when this host's package
# manager cannot be asked. D110: a package something else depends on is not
# offered for removal.
_neovim_package_dependents() {
    local dependents=""
    if [[ "${WORKBENCH_OS}" == "Mac" ]]; then
        command -v brew &>/dev/null \
            && dependents="$(brew uses --installed neovim 2>/dev/null | tr '\n' ' ')"
    else
        case "${WORKBENCH_DISTRO}" in
            rhel|suse)
                # rpm exits 0 and lists packages when something requires it,
                # and exits 1 with "no package requires neovim" when not.
                command -v rpm &>/dev/null \
                    && dependents="$(rpm -q --whatrequires neovim 2>/dev/null | tr '\n' ' ')"
                ;;
            debian)
                # Lines after the "Reverse Depends:" heading, "|" marking an
                # alternative.
                command -v apt-cache &>/dev/null \
                    && dependents="$(apt-cache rdepends --installed neovim 2>/dev/null \
                        | awk '/^Reverse Depends:/{f=1; next} f{gsub(/^[ |]+/, ""); if ($0 != "") print $0}' \
                        | tr '\n' ' ')"
                ;;
            arch)
                # "Required By : a b" (or "None"), which pacman wraps onto
                # indented continuation lines.
                command -v pacman &>/dev/null \
                    && dependents="$(LC_ALL=C pacman -Qi neovim 2>/dev/null | awk '
                        /^Required By/ { sub(/^Required By[ ]*:[ ]*/, ""); out = $0; f = 1; next }
                        f && /^[ ]/    { out = out " " $0; next }
                        f              { f = 0 }
                        END            { print out }')"
                ;;
        esac
    fi
    # Squeeze runs of spaces (pacman pads wrapped lines) and trim the ends.
    dependents="$(printf '%s' "${dependents}" | tr -s '[:space:]' ' ')"
    dependents="${dependents#"${dependents%%[![:space:]]*}"}"
    dependents="${dependents%"${dependents##*[![:space:]]}"}"
    case "${dependents}" in
        ""|None|"no package requires neovim"*) return 0 ;;
    esac
    printf '%s\n' "${dependents}"
}

_neovim_cleanup_package_install() {
    local packaged=""
    if [[ "${WORKBENCH_OS}" == "Mac" ]]; then
        command -v brew &>/dev/null && brew list --versions neovim &>/dev/null \
            && packaged="$(brew list --versions neovim 2>/dev/null)"
    else
        case "${WORKBENCH_DISTRO}" in
            rhel|suse)
                command -v rpm &>/dev/null && rpm -q neovim &>/dev/null \
                    && packaged="$(rpm -q neovim 2>/dev/null)"
                ;;
            debian)
                command -v dpkg &>/dev/null && dpkg -s neovim &>/dev/null \
                    && packaged="$(dpkg -s neovim 2>/dev/null | awk -F': ' '/^Version:/{print $2}')"
                ;;
            arch)
                command -v pacman &>/dev/null && pacman -Q neovim &>/dev/null \
                    && packaged="$(pacman -Q neovim 2>/dev/null)"
                ;;
        esac
    fi
    [[ -z "${packaged}" ]] && return 0

    log_warn "A package-manager-installed Neovim was found: ${packaged}"
    # shellcheck disable=SC2088
    log_warn "~/.local/bin is ahead of it on PATH, so the tarball install takes precedence regardless."

    local dependents
    dependents="$(_neovim_package_dependents)"
    if [[ -n "${dependents}" ]]; then
        log_warn "Not offering to remove the packaged Neovim: ${dependents} depend on it."
        return 0
    fi

    if [[ ! -e /dev/tty ]]; then
        log_warn "Non-interactive shell — leaving the packaged Neovim in place."
        return 0
    fi

    local reply
    _read_prompt "Remove the package-manager Neovim too? [y/N]: " reply
    case "$(_str_lower "${reply}")" in
        y|yes) ;;
        *) log_info "Keeping the package-manager Neovim installed."; return 0 ;;
    esac

    local elevation_cmd
    elevation_cmd="$(get-elevation-command)" || { log_warn "No elevation available — cannot remove the packaged Neovim."; return 0; }

    if [[ "${WORKBENCH_OS}" == "Mac" ]]; then
        brew uninstall neovim
    else
        case "${WORKBENCH_DISTRO}" in
            rhel|suse) ${elevation_cmd} rpm -e neovim ;;
            debian)    ${elevation_cmd} dpkg -r neovim ;;
            arch)      ${elevation_cmd} pacman -Rs --noconfirm neovim ;;
            *) log_warn "Unknown distro — remove the packaged Neovim manually if desired." ;;
        esac
    fi
}

# Prune every ~/.local/opt/nvim-* directory except the one just installed.
_neovim_prune_old_installs() {
    local keep_dir="$1" d
    if [[ -n "${ZSH_VERSION:-}" ]]; then setopt nullglob; else shopt -s nullglob; fi
    for d in "${HOME}/.local/opt"/nvim-*; do
        [[ -d "${d}" && "${d}" != "${keep_dir}" ]] && rm -rf "${d}"
    done
    if [[ -n "${ZSH_VERSION:-}" ]]; then unsetopt nullglob; else shopt -u nullglob; fi
}

# _neovim_foreign_on_path
# True when the nvim that would run (the first on PATH) is not one this
# installer put there. Ours is ~/.local/bin/nvim, a symlink into
# ~/.local/opt/nvim-<tag>. A Neovim from the package manager, mise, Homebrew
# or anything else is the host's (workbench-core D110).
_neovim_foreign_on_path() {
    local found
    found="$(command -v nvim 2>/dev/null)" || return 1
    [[ -n "${found}" ]] || return 1
    if [[ "${found}" == "${HOME}/.local/bin/nvim" && -L "${found}" ]]; then
        case "$(readlink "${found}")" in
            "${HOME}/.local/opt/nvim-"*) return 1 ;;
        esac
    fi
    return 0
}

install-neovim() {
    # D110: workbench changes only state it created. A Neovim that is already
    # on PATH and that this function did not install is left alone: a second
    # copy in ~/.local/bin would either shadow it or, where ~/.local/bin comes
    # later on PATH, be installed and never used. The same function still
    # installs and upgrades its own copy.
    if _neovim_foreign_on_path; then
        log_info "Neovim is already installed ($(command -v nvim)) — not installing the upstream release alongside it. Remove that copy first if you want workbench's."
        return 0
    fi

    log_info "Installing or updating Neovim..."
    command -v curl &>/dev/null || { log_error "curl is required"; return 1; }
    command -v tar  &>/dev/null || { log_error "tar is required";  return 1; }

    local api_response tag
    api_response="$(curl -fsSL https://api.github.com/repos/neovim/neovim/releases/latest 2>/dev/null)"
    tag="$(_neovim_latest_tag "${api_response}")" || return 1

    local install_dir="${HOME}/.local/opt/nvim-${tag}"
    local nvim_bin="${HOME}/.local/bin/nvim"

    if [[ -L "${nvim_bin}" && "$(readlink "${nvim_bin}")" == "${install_dir}/bin/nvim" ]]; then
        log_info "Neovim ${tag} is already installed and symlinked — skipping"
        return 0
    fi

    local asset; asset="$(_neovim_asset_name)" || return 1
    local asset_pattern; asset_pattern="$(printf '%s' "${asset}" | sed 's/\./\\./g')"
    local download_url
    download_url="$(_wb_gh_release_asset_url "${api_response}" "${asset_pattern}\$")"
    if [[ -z "${download_url}" ]]; then
        log_error "neovim: no release asset matching ${asset} in ${tag}"
        return 1
    fi
    # Checked against the SHA-256 GitHub publishes for the asset before
    # anything is extracted; no published digest, no install.
    local digest; digest="$(_wb_gh_asset_digest "${api_response}" "${download_url}")"
    if [[ -z "${digest}" ]]; then
        log_error "neovim: no published SHA-256 for ${asset} in ${tag} — refusing to install"
        return 1
    fi

    _neovim_cleanup_wrapper_script
    _neovim_cleanup_appimage_file
    _neovim_cleanup_package_install

    local tmp_dir; tmp_dir="$(mktemp -d)" || { log_error "neovim: mktemp failed"; return 1; }
    log_info "Downloading ${asset}..."
    if ! _wb_fetch_verified "${download_url}" "${tmp_dir}/${asset}" "${digest}"; then
        rm -rf "${tmp_dir}"; return 1
    fi

    log_info "Extracting to ${install_dir}..."
    mkdir -p "${HOME}/.local/opt"
    rm -rf "${install_dir}"
    mkdir -p "${install_dir}"
    if ! tar -xzf "${tmp_dir}/${asset}" -C "${install_dir}" --strip-components=1; then
        log_error "neovim: extraction failed"
        rm -rf "${tmp_dir}" "${install_dir}"
        return 1
    fi
    rm -rf "${tmp_dir}"

    if [[ "${WORKBENCH_OS}" == "Mac" ]] && command -v xattr &>/dev/null; then
        # Without this, Gatekeeper blocks the binary — the tarball isn't notarized.
        xattr -cr "${install_dir}"
    fi

    mkdir -p "${HOME}/.local/bin"
    ln -sf "${install_dir}/bin/nvim" "${nvim_bin}"

    _neovim_prune_old_installs "${install_dir}"

    if command -v nvim &>/dev/null; then
        log_info "Neovim installed: $(nvim --version 2>/dev/null | head -1)"
    else
        log_warn "nvim not found on PATH after install. Restart your shell or check ~/.local/bin."
    fi
}

# neovim's binary is nvim, not neovim — install-neovim's own final check
# uses the same name.
installed-neovim() {
    command -v nvim &>/dev/null
}

# ── Common CLI tools (workbench-core D139) ────────────────────────────────────
# zoxide, fd, bat, ripgrep, btop, tmux, dig, lsof. The distro package
# first; zoxide, fd, bat and ripgrep fall back to the upstream release
# when there is no package. Package names differ by family, so each
# installer asks _shell_pkg_name.

# _shell_pkg_name <tool> — the package that provides <tool> on this host,
# or nothing when there isn't one to try.
_shell_pkg_name() {
    case "${WORKBENCH_OS}:${WORKBENCH_DISTRO}:$1" in
        Mac:*:dig)            echo bind ;;
        Mac:*:fd)             echo fd ;;
        Mac:*:*)              echo "$1" ;;
        Linux:rhel:fd)        echo fd-find ;;
        Linux:rhel:dig)       echo bind-utils ;;
        Linux:debian:fd)      echo fd-find ;;
        Linux:debian:dig)     echo bind9-dnsutils ;;
        Linux:suse:dig)       echo bind-utils ;;
        Linux:arch:dig)       echo bind ;;
        Linux:rhel:*|Linux:debian:*|Linux:suse:*|Linux:arch:*) echo "$1" ;;
        *)                    ;;
    esac
}

# _shell_pkg_install_or_upgrade <package>
# Installs <package>, or upgrades it when it's already there.
_shell_pkg_install_or_upgrade() {
    local pkg="$1" elevation_cmd
    if [[ "${WORKBENCH_OS}" == "Mac" ]]; then
        command -v brew &>/dev/null || { _shell_brew_missing; return 1; }
        if brew list --versions "${pkg}" &>/dev/null; then
            # `brew upgrade` can exit non-zero for a formula that is already
            # current, which would read as a failed install. Upgrade only
            # when brew lists the formula as outdated.
            if [[ -n "$(brew outdated --quiet "${pkg}" 2>/dev/null)" ]]; then
                brew upgrade "${pkg}"
            else
                log_info "${pkg} is already up to date"
            fi
        else
            brew install "${pkg}"
        fi
        return $?
    fi
    elevation_cmd="$(get-elevation-command)" || return 1
    case "${WORKBENCH_DISTRO}" in
        rhel)
            if rpm -q "${pkg}" &>/dev/null; then
                ${elevation_cmd} dnf upgrade -y "${pkg}"
            else
                ${elevation_cmd} dnf install -y "${pkg}"
            fi
            ;;
        debian)
            # apt-get install upgrades an installed package to the candidate.
            ${elevation_cmd} apt-get update && ${elevation_cmd} apt-get install -y "${pkg}"
            ;;
        suse)
            if rpm -q "${pkg}" &>/dev/null; then
                ${elevation_cmd} zypper --non-interactive update "${pkg}"
            else
                ${elevation_cmd} zypper --non-interactive install "${pkg}"
            fi
            ;;
        arch)
            ${elevation_cmd} pacman -S --needed --noconfirm "${pkg}"
            ;;
        *)
            return 1
            ;;
    esac
}

# _shell_gh_binary_install <owner/repo> <asset-regex> <binary>
# Installs <binary> from the latest GitHub release of <owner/repo> into
# ~/.local/bin. <asset-regex> is matched by _wb_gh_release_asset_url and
# must already pin OS and architecture. The asset is checked against the
# SHA-256 GitHub publishes for it; with none published, nothing is
# installed. Handles .tar.gz and .zip; the binary may sit in a
# subfolder of the archive (fd, bat and ripgrep do this).
_shell_gh_binary_install() {
    local repo="$1" asset_re="$2" bin="$3"
    local api_response url digest tmp_dir asset found

    command -v curl &>/dev/null || { log_error "${bin}: curl is required"; return 1; }
    if ! api_response="$(curl -fsSL "https://api.github.com/repos/${repo}/releases/latest")"; then
        log_error "${bin}: GitHub API request failed (rate limit or network)"
        return 1
    fi
    url="$(_wb_gh_release_asset_url "${api_response}" "${asset_re}")"
    [[ -n "${url}" ]] || { log_error "${bin}: no release asset matching ${asset_re} in ${repo}"; return 1; }
    digest="$(_wb_gh_asset_digest "${api_response}" "${url}")"
    if [[ -z "${digest}" ]]; then
        log_error "${bin}: no published SHA-256 for $(basename "${url}") — refusing to install"
        return 1
    fi

    asset="$(basename "${url}")"
    # Name a missing unpacker here, before downloading anything, rather than
    # report a generic "could not unpack" afterwards on a minimal host.
    case "${asset}" in
        *.tar.gz|*.tgz) command -v tar &>/dev/null || { log_error "${bin}: tar is required to unpack ${asset}"; return 1; } ;;
        *.zip)          command -v unzip &>/dev/null || { log_error "${bin}: unzip is required to unpack ${asset}"; return 1; } ;;
    esac
    tmp_dir="$(mktemp -d)" || { log_error "${bin}: mktemp failed"; return 1; }
    _wb_fetch_verified "${url}" "${tmp_dir}/${asset}" "${digest}" || { rm -rf "${tmp_dir}"; return 1; }

    case "${asset}" in
        *.tar.gz|*.tgz) tar -xzf "${tmp_dir}/${asset}" -C "${tmp_dir}" ;;
        *.zip)          command -v unzip &>/dev/null && unzip -q "${tmp_dir}/${asset}" -d "${tmp_dir}" ;;
        *)              false ;;
    esac || { log_error "${bin}: could not unpack ${asset}"; rm -rf "${tmp_dir}"; return 1; }

    found="$(command find "${tmp_dir}" -type f -name "${bin}" -perm -u+x 2>/dev/null | head -1)"
    [[ -n "${found}" ]] || { log_error "${bin}: ${asset} has no executable named ${bin}"; rm -rf "${tmp_dir}"; return 1; }

    mkdir -p "${HOME}/.local/bin"
    install -m 755 "${found}" "${HOME}/.local/bin/${bin}" || { rm -rf "${tmp_dir}"; return 1; }
    rm -rf "${tmp_dir}"
    log_info "${bin} installed to ~/.local/bin/${bin} from ${repo}"
}

# _shell_fd_is_sharkdp <path>
# True when <path> is sharkdp's fd. On Debian and Ubuntu `fd` can be
# fdclone, a file manager, whose binary has the same name; sharkdp's fd
# prints "fd <number>" for --version, and fdclone does not. stdin is closed
# so a file manager never waits for a keypress.
_shell_fd_is_sharkdp() {
    local out
    out="$("$1" --version 2>/dev/null </dev/null | head -1)"
    case "${out}" in
        "fd "[0-9]*) return 0 ;;
    esac
    return 1
}

# _shell_cli_found <tool> <binary>...
# Prints the path of the first of <binary>... on PATH that is this tool,
# or nothing. Only real paths count: `command -v` also names aliases and
# functions. For fd, a binary called `fd` must pass _shell_fd_is_sharkdp.
_shell_cli_found() {
    local tool="$1" bin path
    shift
    for bin in "$@"; do
        path="$(command -v "${bin}" 2>/dev/null)" || continue
        [[ "${path}" == /* ]] || continue
        if [[ "${tool}" == "fd" && "${bin}" == "fd" ]]; then
            _shell_fd_is_sharkdp "${path}" || continue
        fi
        printf '%s\n' "${path}"
        return 0
    done
    return 1
}

# _shell_cli_is_ours <tool> <path> (workbench-core D110)
# True when this installer would have put <path> there: the package
# manager's directories (Homebrew's bin on macOS), plus ~/.local/bin for
# the four tools that have a binary fallback. Anything else (a cargo or
# mise copy, /usr/local/bin) is the host's.
_shell_cli_is_ours() {
    local tool="$1" path="$2" brew_prefix=""
    if [[ "${WORKBENCH_OS}" == "Mac" ]]; then
        command -v brew &>/dev/null && brew_prefix="$(brew --prefix 2>/dev/null)"
        [[ -n "${brew_prefix}" && "${path}" == "${brew_prefix}/bin/"* ]] && return 0
    else
        case "${path}" in
            /usr/bin/*|/bin/*|/usr/sbin/*|/sbin/*) return 0 ;;
        esac
    fi
    if _shell_cli_has_binary_route "${tool}"; then
        [[ "${path}" == "${HOME}/.local/bin/"* ]] && return 0
    fi
    return 1
}

# _shell_cli_has_binary_route <tool> — the tools with an upstream-release
# fallback when the distro has no package.
_shell_cli_has_binary_route() {
    case "$1" in
        zoxide|fd|bat|ripgrep) return 0 ;;
    esac
    return 1
}

# _shell_cli_binary_install <tool> — the upstream-release fallback (Linux).
# The asset regexes pin the target and architecture, end in `$` so the
# .sha256 and .deb files next to each archive can't match, and escape dots.
_shell_cli_binary_install() {
    local tool="$1" arch
    case "${WORKBENCH_ARCH}" in
        x86_64)        arch="x86_64" ;;
        aarch64|arm64) arch="aarch64" ;;
        *) log_error "${tool}: no upstream release for architecture ${WORKBENCH_ARCH}"; return 1 ;;
    esac
    case "${tool}" in
        zoxide)
            _shell_gh_binary_install "ajeetdsouza/zoxide" \
                "/zoxide-[0-9.]+-${arch}-unknown-linux-musl\.tar\.gz\$" zoxide ;;
        fd)
            _shell_gh_binary_install "sharkdp/fd" \
                "/fd-v[0-9.]+-${arch}-unknown-linux-musl\.tar\.gz\$" fd ;;
        bat)
            _shell_gh_binary_install "sharkdp/bat" \
                "/bat-v[0-9.]+-${arch}-unknown-linux-musl\.tar\.gz\$" bat ;;
        ripgrep)
            _shell_gh_binary_install "BurntSushi/ripgrep" \
                "/ripgrep-[0-9.]+-${arch}-unknown-linux-musl\.tar\.gz\$" rg ;;
        *) return 1 ;;
    esac
}

# _shell_cli_epel_hint <tool> <package>
# On a RHEL-family host that is not Fedora, a missing package usually means
# EPEL is not enabled. Workbench does not enable it. Silent when the package
# is available, so a network failure is not blamed on the repos.
_shell_cli_epel_hint() {
    local tool="$1" pkg="$2"
    [[ "${WORKBENCH_DISTRO}" == "rhel" ]] || return 0
    [[ "${WORKBENCH_DISTRO_ID:-}" == "fedora" ]] && return 0
    command -v dnf &>/dev/null || return 0
    dnf -q list --available "${pkg}" &>/dev/null && return 0
    log_error "${tool}: not in the enabled repos — on RHEL, Rocky and Alma it comes from EPEL"
}

# _shell_cli_install <tool> <binary>...
# The common installer: ownership check, the package, the upstream release
# when the tool has one, and a check that the binary is on PATH.
# <binary>... are the names the tool can have on PATH, best first.
_shell_cli_install() {
    local tool="$1" pkg ok=1 found
    shift
    log_info "Installing or updating ${tool}..."

    found="$(_shell_cli_found "${tool}" "$@")"
    if [[ -n "${found}" ]]; then
        # dig and lsof come with macOS; there is nothing to install.
        if [[ "${WORKBENCH_OS}" == "Mac" ]]; then
            case "${tool}" in
                dig|lsof) log_info "${tool} ships with macOS (${found})"; return 0 ;;
            esac
        fi
        if ! _shell_cli_is_ours "${tool}" "${found}"; then
            log_info "${tool} is already installed (${found}) — leaving it; workbench installs only its own copy"
            return 0
        fi
    fi

    case "${WORKBENCH_OS}" in
        Mac|Linux) ;;
        *) log_error "${tool}: unsupported OS ${WORKBENCH_OS}"; return 1 ;;
    esac

    pkg="$(_shell_pkg_name "${tool}")"
    if [[ -n "${pkg}" ]]; then
        if _shell_pkg_install_or_upgrade "${pkg}"; then
            ok=0
        elif [[ "${tool}" == "dig" && "${WORKBENCH_DISTRO}" == "debian" ]] \
            && ! apt-cache show "${pkg}" &>/dev/null; then
            # Older Debian and Ubuntu name it dnsutils.
            log_info "dig: ${pkg} is not available here — trying dnsutils"
            _shell_pkg_install_or_upgrade dnsutils && ok=0
        else
            [[ "${WORKBENCH_OS}" == "Linux" ]] && _shell_cli_epel_hint "${tool}" "${pkg}"
        fi
    elif [[ "${WORKBENCH_OS}" == "Linux" ]]; then
        log_warn "${tool}: no package known for distro '${WORKBENCH_DISTRO}'"
    fi

    if [[ "${ok}" -ne 0 && "${WORKBENCH_OS}" == "Linux" ]] && _shell_cli_has_binary_route "${tool}"; then
        log_info "${tool}: no usable package — installing the upstream release to ~/.local/bin"
        _shell_cli_binary_install "${tool}" && ok=0
    fi

    if [[ "${ok}" -ne 0 ]]; then
        if [[ "${tool}" == "btop" && "${WORKBENCH_DISTRO}" == "debian" ]]; then
            log_error "btop: this Debian or Ubuntu release has no btop package (Debian 11 has none). Upgrade the release or install btop yourself."
        else
            log_error "${tool}: could not be installed"
        fi
        return 1
    fi

    if [[ -z "$(_shell_cli_found "${tool}" "$@")" ]]; then
        log_warn "${tool} not on PATH after install — check ~/.local/bin is in PATH"
        return 1
    fi
}

# _shell_debian_family — true on Debian and Ubuntu, where fd and bat are
# installed as fdfind and batcat.
_shell_debian_family() {
    [[ "${WORKBENCH_OS}" == "Linux" && "${WORKBENCH_DISTRO}" == "debian" ]]
}

# _shell_module_name — the name this module is registered under. Core
# files it at <modules dir>/<name>/current/shell/installers.sh and gives
# sourced files no variable holding <name>, so it is read from this file's
# path (shell/preferences.sh does the same). Any other path, such as a
# developer's checkout, is "shell".
_shell_module_name() {
    local src="${BASH_SOURCE[0]:-}" dir
    case "${src}" in
        */*/current/shell/*)
            dir="${src%/current/shell/*}"
            printf '%s\n' "${dir##*/}"
            return 0
            ;;
    esac
    printf 'shell\n'
}

# _shell_tmux_layer_active — true when workbench-core has put this module's
# tmux layer block into the user's tmux config.
_shell_tmux_layer_active() {
    local f marker
    marker=">>> workbench $(_shell_module_name)/tmux.conf"
    for f in "${HOME}/.tmux.conf" "${XDG_CONFIG_HOME:-${HOME}/.config}/tmux/tmux.conf" "${HOME}/.config/tmux/tmux.conf"; do
        [[ -f "${f}" ]] && grep -qF "${marker}" "${f}" 2>/dev/null && return 0
    done
    return 1
}

# ── zoxide ────────────────────────────────────────────────────────────────────

install-zoxide() {
    _shell_cli_install zoxide zoxide || return 1

    # Resolve the config folder before printing it. The overrides file is
    # deployed once and never updated, so a host that has had it for a while
    # may not have the ZOXIDE_CMD line in it; name settings.sh when there is
    # no overrides file at all.
    local overrides_dir shell_file
    overrides_dir="${WORKBENCH_OVERRIDES_DIR:-${XDG_CONFIG_HOME:-${HOME}/.config}/workbench/local/overrides}"
    shell_file="${overrides_dir}/$(_shell_module_name).sh"
    [[ -f "${shell_file}" ]] || shell_file="${overrides_dir%/*}/settings.sh"
    # A literal ~ for display; the case form behaves the same in bash 3.2.
    # shellcheck disable=SC2088
    case "${shell_file}" in
        "${HOME}"/*) shell_file="~/${shell_file#"${HOME}"/}" ;;
    esac
    # command cat: a host may alias cat to bat (D110).
    command cat <<NOTE
zoxide is installed. Open a new shell, then:
  z <part of a path>   jump to a directory you've visited
  zi                   pick one interactively

To make cd itself use zoxide, add this line to
  ${shell_file}
    export ZOXIDE_CMD="cd"
and open a new shell (cdi then becomes the picker).
NOTE
}

# ── fd ────────────────────────────────────────────────────────────────────────

install-fd() {
    _shell_cli_install fd fdfind fd || return 1
    if _shell_debian_family && command -v fdfind &>/dev/null; then
        log_info "fd is installed as fdfind on this distro — workbench aliases fd to it, and fzf uses it directly"
    fi
}

# ── bat ───────────────────────────────────────────────────────────────────────

install-bat() {
    _shell_cli_install bat bat batcat || return 1
    if _shell_debian_family && command -v batcat &>/dev/null; then
        log_info "bat is installed as batcat on this distro — workbench aliases bat to it, and fzf uses it directly"
    fi
}

# ── ripgrep ───────────────────────────────────────────────────────────────────

install-ripgrep() {
    _shell_cli_install ripgrep rg
}

# ── btop, tmux, dig, lsof ─────────────────────────────────────────────────────

install-btop() {
    _shell_cli_install btop btop
}

install-tmux() {
    _shell_cli_install tmux tmux || return 1
    if _shell_tmux_layer_active; then
        log_info "workbench-shell's tmux defaults are already layered into your tmux.conf"
    fi
}

install-dig() {
    _shell_cli_install dig dig
}

install-lsof() {
    _shell_cli_install lsof lsof
}

# installed-fd: a binary called `fd` counts only when it is sharkdp's fd, so
# Debian's fdclone package does not make fd look installed.
installed-zoxide()  { command -v zoxide &>/dev/null; }
installed-fd() {
    command -v fdfind &>/dev/null && return 0
    local path
    path="$(command -v fd 2>/dev/null)" || return 1
    [[ "${path}" == /* ]] && _shell_fd_is_sharkdp "${path}"
}
installed-bat()     { command -v bat &>/dev/null || command -v batcat &>/dev/null; }
installed-ripgrep() { command -v rg &>/dev/null; }
installed-btop()    { command -v btop &>/dev/null; }
installed-tmux()    { command -v tmux &>/dev/null; }
installed-dig()     { command -v dig &>/dev/null; }
installed-lsof()    { command -v lsof &>/dev/null; }
