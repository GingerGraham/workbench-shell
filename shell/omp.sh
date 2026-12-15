#!/usr/bin/env bash
# shell/omp.sh — workbench-shell
# oh-my-posh prompt engine. Registered at tier: tools (workbench.yml),
# sourced unconditionally — self-guards on presence and wins the
# prompt-engine election over starship/oh-my-zsh by loading first (register
# order in workbench.yml), unless WORKBENCH_OVERRIDE_PROMPT_ENGINE forces a
# different engine (workbench-core ARCHITECTURE.md §12 D48, see
# shell/overrides.sh). workbench-core's loader has no hardcoded
# prompt-election logic (principle 4) — each prompt-engine file here is
# responsible for its own guard and for setting WORKBENCH_PROMPT_SET=true
# (contracts/core-api.md's prompt-ownership convention) so the loader's own
# fallback PS1/PROMPT is skipped.

# Availability (workbench-core docs/guide/module-authoring.md): the functions
# below exist only once oh-my-posh has won the election. Declared before
# the early returns, since listings read this file statically.
_shell_omp_active() { command -v oh-my-posh &>/dev/null && [[ "${WORKBENCH_PROMPT_ENGINE:-}" == "omp" ]]; }
_wb_alias_availability --needs "oh-my-posh as the prompt engine" --install oh-my-posh \
    _shell_omp_active omp-themes set-omp-theme set-omp-theme-permanent

[[ "${WORKBENCH_PLAIN_SHELL:-false}" == "true" ]] && return 0

if [[ -n "${WORKBENCH_OVERRIDE_PROMPT_ENGINE:-}" ]]; then
    [[ "${WORKBENCH_OVERRIDE_PROMPT_ENGINE}" == "omp" ]] || return 0
    if ! command -v oh-my-posh &>/dev/null; then
        log_warn "oh-my-posh: WORKBENCH_OVERRIDE_PROMPT_ENGINE=omp but oh-my-posh is not installed — falling through"
        return 0
    fi
else
    command -v oh-my-posh &>/dev/null || return 0
fi

# ── Theme resolution ──────────────────────────────────────────────────────────
# XDG-standard install location used by `oh-my-posh init` and the official
# install script; then Homebrew's (Apple silicon, then Intel); then manual
# ~/bin installs that store themes locally.
OMP_THEME="${OMP_THEME:-atomic}"

OMP_THEME_DIR=""
for _omp_dir in "${HOME}/.cache/oh-my-posh/themes" \
                "${HOMEBREW_PREFIX:-/opt/homebrew}/opt/oh-my-posh/themes" \
                "/usr/local/opt/oh-my-posh/themes" \
                "${HOME}/themes"; do
    if [[ -d "${_omp_dir}" ]]; then
        OMP_THEME_DIR="${_omp_dir}"
        break
    fi
done
unset _omp_dir
# Debug, not a warning: it would print on every shell start.
[[ -n "${OMP_THEME_DIR}" ]] || log_debug "oh-my-posh: theme directory not found; using oh-my-posh's built-in default"

export OMP_THEME OMP_THEME_DIR

# ── Init ──────────────────────────────────────────────────────────────────────
if [[ -n "${OMP_THEME_DIR}" ]] && [[ -f "${OMP_THEME_DIR}/${OMP_THEME}.omp.json" ]]; then
    eval "$(oh-my-posh init "${WORKBENCH_SHELL}" --config "${OMP_THEME_DIR}/${OMP_THEME}.omp.json")"
    log_debug "oh-my-posh: initialised with theme '${OMP_THEME}'"
else
    eval "$(oh-my-posh init "${WORKBENCH_SHELL}")"
    log_debug "oh-my-posh: initialised with built-in default (theme '${OMP_THEME}' not found)"
fi

export WORKBENCH_PROMPT_ENGINE="omp"
export WORKBENCH_PROMPT_SET=true

# ── functions ─────────────────────────────────────────────────────────────────

# List available themes in the terminal with live previews.
omp-themes() {
    if [[ -z "${OMP_THEME_DIR}" ]]; then
        log_error "omp-themes: OMP_THEME_DIR is not set"
        return 1
    fi
    # Declared once, outside the loop: zsh prints "name=value" when an
    # already-local name is re-declared without a value (D157).
    local theme_file theme_name
    command find "${OMP_THEME_DIR}" -maxdepth 1 -type f -name "*.omp.json" | sort | while read -r theme_file; do
        theme_name="$(basename "${theme_file}" .omp.json)"
        echo ""
        echo "Theme: ${theme_name}"
        oh-my-posh print primary --config "${theme_file}"
        echo ""
    done
}

# Temporarily switch to a different theme in the current session.
set-omp-theme() {
    if [[ -z "${1}" ]]; then
        log_error "set-omp-theme: no theme name provided"
        echo "Usage:   set-omp-theme <theme_name>"
        echo "Example: set-omp-theme jandedobbeleer"
        echo "Themes:  https://ohmyposh.dev/docs/themes  |  omp-themes"
        return 1
    fi
    if [[ "${#}" -gt 1 ]]; then
        log_error "set-omp-theme: expected 1 argument, got ${#}"
        echo "Usage:   set-omp-theme <theme_name>"
        return 1
    fi
    if [[ -z "${OMP_THEME_DIR}" ]]; then
        log_error "set-omp-theme: OMP_THEME_DIR is not set"
        return 1
    fi
    if [[ ! -f "${OMP_THEME_DIR}/${1}.omp.json" ]]; then
        log_error "set-omp-theme: theme '${1}' not found in ${OMP_THEME_DIR}"
        echo "Run 'omp-themes' to list available themes."
        return 1
    fi
    eval "$(oh-my-posh init "${WORKBENCH_SHELL}" --config "${OMP_THEME_DIR}/${1}.omp.json")"
    OMP_THEME="${1}"
    log_debug "oh-my-posh: switched to theme '${1}' for this session"
}

# Permanently update OMP_THEME by exporting it into this module's own
# overrides file (workbench-core ARCHITECTURE.md §12 D48; the file's name is
# the name this module is registered under, see shell/preferences.sh) — NOT
# by editing this file in place. Unlike workbench-precursor (a single
# persistent repo clone), this file lives inside workbench-core's immutable,
# per-sync snapshot (ARCHITECTURE.md principle 6 / §12 D16) — editing it
# directly would be silently discarded on the next sync, and would corrupt
# the sync engine's manifest-hash tracking in the meantime.
set-omp-theme-permanent() {
    if [[ -z "${1}" ]]; then
        log_error "set-omp-theme-permanent: no theme name provided"
        echo "Usage:   set-omp-theme-permanent <theme_name>"
        return 1
    fi
    if [[ "${#}" -gt 1 ]]; then
        log_error "set-omp-theme-permanent: expected 1 argument, got ${#}"
        echo "Usage:   set-omp-theme-permanent <theme_name>"
        return 1
    fi
    if [[ -z "${OMP_THEME_DIR}" ]]; then
        log_error "set-omp-theme-permanent: OMP_THEME_DIR is not set"
        return 1
    fi
    if [[ ! -f "${OMP_THEME_DIR}/${1}.omp.json" ]]; then
        log_error "set-omp-theme-permanent: theme '${1}' not found in ${OMP_THEME_DIR}"
        echo "Run 'omp-themes' to list available themes."
        return 1
    fi

    # Apply in this session
    eval "$(oh-my-posh init "${WORKBENCH_SHELL}" --config "${OMP_THEME_DIR}/${1}.omp.json")"
    OMP_THEME="${1}"

    # Persist: update-or-append an OMP_THEME export in this module's own
    # overrides file, not the shared settings.sh.
    if ! _shell_override_set OMP_THEME "${1}"; then
        log_error "set-omp-theme-permanent: could not write $(_shell_overrides_file)"
        return 1
    fi
    log_info "oh-my-posh: theme '${1}' set permanently in $(_shell_overrides_file)"
}
