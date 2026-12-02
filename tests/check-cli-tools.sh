#!/usr/bin/env bash
# tests/check-cli-tools.sh — workbench-shell, workbench-core D139.
#
# The common CLI tool installers (zoxide, fd, bat, ripgrep, btop, tmux, dig,
# lsof) in shell/installers.sh, and the three files that adapt to them:
# shell/fzf.sh and shell/aliases.sh (fd is `fdfind` on Debian and Ubuntu) and
# shell/zoxide.sh.
#
#   1. every install-<tool> / installed-<tool> pair exists;
#   2. _shell_pkg_name matches the package table for every family;
#   3. installed-fd rejects Debian's fdclone, which is also called `fd`;
#   4. fzf.sh names fdfind before fd, and keeps a host's own command;
#   5. aliases.sh aliases fd to fdfind only when no `fd` command exists;
#   6. zoxide.sh passes the right flags to `zoxide init`, in bash and zsh;
#   7. installers: a copy workbench did not install is left alone, package
#      routes call the right package manager, the binary route installs only
#      what GitHub published a SHA-256 for.
#
# Stubs the Core API surface (no workbench-core checkout needed), as
# tests/check-installers-verified.sh does. Stub binaries on a private PATH
# stand in for every tool. zsh checks SKIP: when zsh is not installed.
# Plain bash, numbered OK:/FAIL: checks, no framework. No network.
#
# SC2015: '[[ cond ]] && ok || fail' is this suite's assertion idiom.
# SC2016: generated script text is expanded by the shell it runs in.
# SC2317, SC2329: stubs are called by the sourced installers, not directly.
# shellcheck disable=SC2015,SC2016,SC2317,SC2329
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

FAILED=0
check_no=0
ok()   { check_no=$((check_no + 1)); echo "OK:   [$check_no] $*"; }
fail() { check_no=$((check_no + 1)); echo "FAIL: [$check_no] $*"; FAILED=$((FAILED + 1)); }

# Resolved to an absolute path now: later the PATH is cut down to system
# utilities, and on macOS sha256sum, if present, is Homebrew's.
SHA256_BIN="$(command -v sha256sum 2>/dev/null || command -v shasum 2>/dev/null || true)"
if [[ -n "${SHA256_BIN}" ]]; then
    case "${SHA256_BIN}" in
        */shasum) sha256_of() { "${SHA256_BIN}" -a 256 "$1" | awk '{print $1}'; } ;;
        *)        sha256_of() { "${SHA256_BIN}" "$1" | awk '{print $1}'; } ;;
    esac
else
    echo "SKIP: neither sha256sum nor shasum is installed"
    exit 0
fi

WORK="$(mktemp -d)"
trap 'rm -rf "${WORK}"' EXIT
REAL_HOME="${HOME}"
export HOME="${WORK}/home"
mkdir -p "${HOME}" "${WORK}/bin" "${WORK}/empty" "${WORK}/base"
# A PATH of the system utilities with the tools under test, and the package
# managers, left out, so that an fd, fdfind or rg the host has installed
# (Debian's fd-find, say) is never found. Stub tools go in ${WORK}/bin, ahead
# of it.
for _dir in /usr/bin /bin; do
    for _f in "${_dir}"/*; do
        _n="${_f##*/}"
        case "${_n}" in
            fd|fdfind|fdclone|rg|bat|batcat|zoxide|btop|tmux|dig|lsof|brew|dnf|yum|rpm|apt-get|apt-cache|pacman|zypper|sudo|run0) continue ;;
        esac
        [[ -e "${WORK}/base/${_n}" ]] || ln -s "${_f}" "${WORK}/base/${_n}" 2>/dev/null
    done
done
unset _dir _f _n
CALL_LOG="${WORK}/calls"
: > "${CALL_LOG}"
OUTPUT_LOG="${WORK}/messages"
: > "${OUTPUT_LOG}"

# ── Stubs standing in for workbench-core's Core API ─────────────────────────
log_info()  { printf 'INFO: %s\n' "$*" >> "${OUTPUT_LOG}"; }
log_warn()  { printf 'WARN: %s\n' "$*" >> "${OUTPUT_LOG}"; }
log_error() { printf 'ERROR: %s\n' "$*" >> "${OUTPUT_LOG}"; }
log_debug() { :; }
# `env` runs the next word as a command, so "${elevation_cmd} dnf …" calls
# the stub dnf on PATH and nothing is elevated.
get-elevation-command() { echo "env"; }
_shell_brew_missing() { log_error "brew is required on macOS"; }

_wb_gh_release_asset_url() {
    local api_response="$1" pattern="$2"
    printf '%s' "${api_response}" \
        | grep -Eo '"browser_download_url": *"[^"]+"' \
        | sed -E 's/.*"(https[^"]+)"/\1/' \
        | grep -E "${pattern}" \
        | head -1
}
_wb_gh_asset_digest() {
    local api_json="$1" asset_url="$2"
    printf '%s' "${api_json}" \
        | grep -oE '"(digest|browser_download_url)"[[:space:]]*:[[:space:]]*("[^"]*"|null)' \
        | sed -E 's/^"(digest|browser_download_url)"[[:space:]]*:[[:space:]]*"?([^"]*)"?$/\1 \2/' \
        | awk -v want="${asset_url}" '
            $1 == "digest" { last_digest = $2; next }
            $1 == "browser_download_url" {
                if ($2 == want) { print last_digest; exit }
                last_digest = ""
            }
          ' \
        | sed -n 's/^sha256://p'
}
# Copies the fixture archive named by FIXTURE_ARCHIVE; no network.
_download_file_robust() { echo "download $1" >> "${CALL_LOG}"; cp "${FIXTURE_ARCHIVE}" "$2"; }
_wb_fetch_verified() {
    local url="$1" dest="$2" expected="$3" actual
    _download_file_robust "${url}" "${dest}.part" || return 1
    actual="$(sha256_of "${dest}.part")"
    if [[ "${actual}" != "${expected}" ]]; then
        log_error "SHA-256 mismatch"
        rm -f "${dest}.part"
        return 1
    fi
    mv -f "${dest}.part" "${dest}"
}

# A stub on the private PATH. mkstub <name> [<script body after the shebang>]
mkstub() {
    printf '#!/bin/sh\n%s\n' "${2:-exit 0}" > "${WORK}/bin/$1"
    chmod +x "${WORK}/bin/$1"
}
clear_stubs() { rm -f "${WORK}/bin/"*; }

# shellcheck source=../shell/installers.sh
WORKBENCH_OS=Linux WORKBENCH_DISTRO=rhel WORKBENCH_ARCH=x86_64
. "${REPO_ROOT}/shell/installers.sh"

TOOLS="zoxide fd bat ripgrep btop tmux dig lsof"

# ── 1. Every installer and predicate exists ─────────────────────────────────
missing=""
for t in ${TOOLS}; do
    typeset -f "install-${t}" >/dev/null 2>&1 || missing="${missing} install-${t}"
    typeset -f "installed-${t}" >/dev/null 2>&1 || missing="${missing} installed-${t}"
done
[[ -z "${missing}" ]] \
    && ok "install-<tool> and installed-<tool> are defined for all eight tools" \
    || fail "missing:${missing}"

# ── 2. _shell_pkg_name matches the table ────────────────────────────────────
# Expected packages, one line per tool: tool mac rhel debian suse arch.
PKG_TABLE="zoxide zoxide zoxide zoxide zoxide zoxide
fd fd fd-find fd-find fd fd
bat bat bat bat bat bat
ripgrep ripgrep ripgrep ripgrep ripgrep ripgrep
btop btop btop btop btop btop
tmux tmux tmux tmux tmux tmux
dig bind bind-utils bind9-dnsutils bind-utils bind
lsof lsof lsof lsof lsof lsof"
bad=""
while read -r tool mac rhel debian suse arch; do
    [[ "$(WORKBENCH_OS=Mac WORKBENCH_DISTRO=unknown _shell_pkg_name "${tool}")" == "${mac}" ]]    || bad="${bad} Mac:${tool}"
    [[ "$(WORKBENCH_OS=Linux WORKBENCH_DISTRO=rhel _shell_pkg_name "${tool}")" == "${rhel}" ]]     || bad="${bad} rhel:${tool}"
    [[ "$(WORKBENCH_OS=Linux WORKBENCH_DISTRO=debian _shell_pkg_name "${tool}")" == "${debian}" ]] || bad="${bad} debian:${tool}"
    [[ "$(WORKBENCH_OS=Linux WORKBENCH_DISTRO=suse _shell_pkg_name "${tool}")" == "${suse}" ]]     || bad="${bad} suse:${tool}"
    [[ "$(WORKBENCH_OS=Linux WORKBENCH_DISTRO=arch _shell_pkg_name "${tool}")" == "${arch}" ]]     || bad="${bad} arch:${tool}"
    [[ -z "$(WORKBENCH_OS=Linux WORKBENCH_DISTRO=unknown _shell_pkg_name "${tool}")" ]]            || bad="${bad} unknown:${tool}"
done <<< "${PKG_TABLE}"
[[ -z "${bad}" ]] \
    && ok "_shell_pkg_name: every tool x {Mac, rhel, debian, suse, arch} matches the table, unknown prints nothing" \
    || fail "_shell_pkg_name mismatches:${bad}"

# ── 3. installed-fd ─────────────────────────────────────────────────────────
SAVED_PATH="${PATH}"
PATH="${WORK}/bin:${WORK}/base"
clear_stubs
if true; then
    installed-fd && fail "installed-fd: true with no fd at all" || ok "installed-fd: false with no fd at all"
    mkstub fdfind 'echo "fdfind 10.2.0"'
    installed-fd && ok "installed-fd: true with a stub fdfind" || fail "installed-fd: false with a stub fdfind"
    clear_stubs
    mkstub fd 'echo "fd 10.2.0"'
    installed-fd && ok "installed-fd: true with a stub fd printing 'fd 10.2.0'" || fail "installed-fd: false for sharkdp's fd"
    clear_stubs
    mkstub fd 'echo "FD (File & Directory tool) version 3.01h"'
    installed-fd && fail "installed-fd: true for fdclone" || ok "installed-fd: false for a stub fd printing fdclone's version text"
    clear_stubs
    mkstub fd 'echo "fd: a file manager"'
    installed-fd && fail "installed-fd: true for text that merely starts with fd" || ok "installed-fd: false unless 'fd ' is followed by a digit"
fi
PATH="${SAVED_PATH}"

# ── 4. fzf.sh ───────────────────────────────────────────────────────────────
# run_fzf <path-dir> [VAR=value ...] — fzf.sh in a clean environment; prints
# FZF_DEFAULT_COMMAND, FZF_CTRL_T_COMMAND and FZF_ALT_C_COMMAND, one per line.
run_fzf() {
    local pathdir="$1" script="${WORK}/fzf-case.sh"
    shift
    {
        echo 'log_debug() { :; }; log_warn() { :; }'
        echo "WORKBENCH_SHELL=bash source '${REPO_ROOT}/shell/fzf.sh'"
        printf '%s\n' 'printf "%s\n" "${FZF_DEFAULT_COMMAND-<unset>}" "${FZF_CTRL_T_COMMAND-<unset>}" "${FZF_ALT_C_COMMAND-<unset>}"'
    } > "${script}"
    command env -i HOME="${HOME}" PATH="${pathdir}" "$@" "$(command -v bash)" "${script}" 2>&1
}
mkdir -p "${WORK}/p-fdfind" "${WORK}/p-fd" "${WORK}/p-both"
printf '#!/bin/sh\nexit 0\n' > "${WORK}/p-fdfind/fdfind"
printf '#!/bin/sh\nexit 0\n' > "${WORK}/p-fd/fd"
cp "${WORK}/p-fdfind/fdfind" "${WORK}/p-both/fdfind"
cp "${WORK}/p-fd/fd" "${WORK}/p-both/fd"
chmod +x "${WORK}/p-fdfind/fdfind" "${WORK}/p-fd/fd" "${WORK}/p-both/fdfind" "${WORK}/p-both/fd"

out="$(run_fzf "${WORK}/p-fdfind")"
[[ "$(printf '%s\n' "${out}" | sed -n 1p)" == "fdfind --type f --hidden --follow --exclude .git" \
    && "$(printf '%s\n' "${out}" | sed -n 3p)" == "fdfind --type d --hidden --follow --exclude .git" ]] \
    && ok "fzf.sh: only fdfind on PATH: both commands start with fdfind" \
    || fail "fzf.sh with fdfind only: ${out}"
out="$(run_fzf "${WORK}/p-both")"
[[ "$(printf '%s\n' "${out}" | sed -n 1p)" == "fdfind "* ]] \
    && ok "fzf.sh: fdfind and fd both on PATH: fdfind wins" \
    || fail "fzf.sh with both: ${out}"
out="$(run_fzf "${WORK}/p-fd")"
[[ "$(printf '%s\n' "${out}" | sed -n 1p)" == "fd --type f --hidden --follow --exclude .git" ]] \
    && ok "fzf.sh: only fd on PATH: unchanged from before, fd" \
    || fail "fzf.sh with fd only: ${out}"
out="$(run_fzf "${WORK}/empty")"
[[ "$(printf '%s\n' "${out}" | sed -n 1p)" == "<unset>" && "$(printf '%s\n' "${out}" | sed -n 3p)" == "<unset>" ]] \
    && ok "fzf.sh: neither on PATH: the commands stay unset" \
    || fail "fzf.sh with neither: ${out}"
out="$(run_fzf "${WORK}/p-fdfind" FZF_DEFAULT_COMMAND=host-command)"
[[ "$(printf '%s\n' "${out}" | sed -n 1p)" == "host-command" && "$(printf '%s\n' "${out}" | sed -n 2p)" == "host-command" ]] \
    && ok "fzf.sh: a host's FZF_DEFAULT_COMMAND is kept (and CTRL-T follows it)" \
    || fail "fzf.sh with a preset command: ${out}"
# The helper variable must not leak into the user's shell.
script="${WORK}/fzf-leak.sh"
printf '%s\n' 'log_debug() { :; }' "WORKBENCH_SHELL=bash source '${REPO_ROOT}/shell/fzf.sh'" 'echo "leak=${_wb_fzf_fd-<unset>}"' > "${script}"
out="$(command env -i HOME="${HOME}" PATH="${WORK}/p-fdfind" "$(command -v bash)" "${script}" 2>&1)"
[[ "${out}" == "leak=<unset>" ]] && ok "fzf.sh: leaves no helper variable behind" || fail "fzf.sh leaked a variable: ${out}"

# ── 5. aliases.sh: the fd alias ─────────────────────────────────────────────
# Uses the same Core API stand-ins as tests/check-alias-yield.sh.
run_aliases() {
    local shell_bin="$1" pathdir="$2" after="${3:-:}" script="${WORK}/alias-case.sh"
    {
        [[ "${shell_bin}" == "bash" ]] && echo 'shopt -s expand_aliases'
        printf '%s\n' \
            'log_error() { echo "ERROR: $*"; }' \
            '_wb_alias_availability() { :; }' \
            '_wb_declare_availability() { :; }' \
            '_wb_availability_needs() { :; }' \
            ". '${REPO_ROOT}/tests/fixtures/workbench-alias-double.sh'"
        echo "source '${REPO_ROOT}/shell/aliases.sh' || exit 9"
        printf '%s\n' "${after}"
    } > "${script}"
    command env -i HOME="${HOME}" PATH="${pathdir}:${WORK}/base" WORKBENCH_OS=Linux "$(command -v "${shell_bin}")" "${script}" 2>&1
}
for sh in bash zsh; do
    if ! command -v "${sh}" &>/dev/null; then echo "SKIP: ${sh} not installed"; continue; fi
    out="$(run_aliases "${sh}" "${WORK}/p-fdfind" 'alias fd')"
    case "${out}" in
        *"fd="*fdfind*) ok "${sh}: aliases.sh defines fd as fdfind when only fdfind exists" ;;
        *) fail "${sh}: fd alias missing with only fdfind: ${out}" ;;
    esac
    out="$(run_aliases "${sh}" "${WORK}/p-both" 'alias fd >/dev/null 2>&1 && echo DEFINED || echo MISSING' | tail -1)"
    [[ "${out}" == "MISSING" ]] \
        && ok "${sh}: aliases.sh leaves fd alone when an fd command exists (it could be fdclone)" \
        || fail "${sh}: fd aliased although an fd command exists: ${out}"
    out="$(run_aliases "${sh}" "${WORK}/empty" 'alias fd >/dev/null 2>&1 && echo DEFINED || echo MISSING' | tail -1)"
    [[ "${out}" == "MISSING" ]] \
        && ok "${sh}: no fd alias without fdfind" \
        || fail "${sh}: fd aliased with no fdfind: ${out}"
    # A reload: the alias workbench set is refreshed, not mistaken for an fd command.
    out="$(run_aliases "${sh}" "${WORK}/p-fdfind" "source '${REPO_ROOT}/shell/aliases.sh'; alias fd" | tail -1)"
    case "${out}" in
        *fdfind*) ok "${sh}: a reload keeps the fd alias" ;;
        *) fail "${sh}: fd alias lost on reload: ${out}" ;;
    esac
done

# ── 6. zoxide.sh ────────────────────────────────────────────────────────────
mkdir -p "${WORK}/zbin"
cat > "${WORK}/zbin/zoxide" <<'STUB'
#!/bin/sh
# Records its arguments and prints a minimal init.
printf '%s\n' "$*" >> "${ZLOG}"
echo '__zoxide_z() { :; }'
STUB
chmod +x "${WORK}/zbin/zoxide"

# run_zoxide <shell> <setup-lines> [env VAR=value ...] — prints the recorded
# zoxide arguments, one call per line, then the messages the file logged.
run_zoxide() {
    local shell_bin="$1" setup="$2" script="${WORK}/zoxide-case.sh"
    shift 2
    : > "${WORK}/zlog"
    {
        echo 'log_debug() { :; }; log_warn() { echo "WARN: $*"; }'
        echo '_wb_declare_availability() { :; }'
        printf '%s\n' "${setup}"
        echo "WORKBENCH_SHELL='${shell_bin}' source '${REPO_ROOT}/shell/zoxide.sh'"
    } > "${script}"
    command env -i HOME="${HOME}" PATH="${WORK}/zbin:/usr/bin:/bin" ZLOG="${WORK}/zlog" \
        XDG_DATA_HOME="${WORK}/xdg-data" "$@" "$(command -v "${shell_bin}")" "${script}" 2>&1
    echo "CALLS:"
    cat "${WORK}/zlog"
}

for sh in bash zsh; do
    if ! command -v "${sh}" &>/dev/null; then echo "SKIP: ${sh} not installed"; continue; fi

    out="$(run_zoxide "${sh}" ':')"
    [[ "$(printf '%s\n' "${out}" | sed -n '/^CALLS:/,$p' | sed 1d)" == "init --cmd z ${sh}" ]] \
        && ok "${sh}: default: zoxide init --cmd z ${sh}" \
        || fail "${sh}: default: ${out}"

    out="$(run_zoxide "${sh}" ':' ZOXIDE_CMD=cd)"
    [[ "$(printf '%s\n' "${out}" | sed -n '/^CALLS:/,$p' | sed 1d)" == "init --cmd cd ${sh}" ]] \
        && ok "${sh}: ZOXIDE_CMD=cd: zoxide init --cmd cd ${sh}" \
        || fail "${sh}: ZOXIDE_CMD=cd: ${out}"

    out="$(run_zoxide "${sh}" ':' ZOXIDE_CMD=9x)"
    [[ "${out}" == *"WARN: zoxide: ZOXIDE_CMD='9x'"* \
        && "$(printf '%s\n' "${out}" | sed -n '/^CALLS:/,$p' | sed 1d)" == "init --cmd z ${sh}" ]] \
        && ok "${sh}: ZOXIDE_CMD=9x: warns and uses --cmd z" \
        || fail "${sh}: ZOXIDE_CMD=9x: ${out}"

    out="$(run_zoxide "${sh}" 'z() { :; }')"
    [[ "$(printf '%s\n' "${out}" | sed -n '/^CALLS:/,$p' | sed 1d)" == "init --no-cmd ${sh}" ]] \
        && ok "${sh}: an existing z function: zoxide init --no-cmd ${sh}" \
        || fail "${sh}: existing z function: ${out}"

    out="$(run_zoxide "${sh}" 'alias zi="echo mine"')"
    [[ "$(printf '%s\n' "${out}" | sed -n '/^CALLS:/,$p' | sed 1d)" == "init --no-cmd ${sh}" ]] \
        && ok "${sh}: an existing zi alias: zoxide init --no-cmd ${sh}" \
        || fail "${sh}: existing zi alias: ${out}"

    out="$(run_zoxide "${sh}" '__zoxide_z() { :; }')"
    [[ -z "$(printf '%s\n' "${out}" | sed -n '/^CALLS:/,$p' | sed 1d)" ]] \
        && ok "${sh}: __zoxide_z already defined: zoxide is not called at all" \
        || fail "${sh}: already initialised: ${out}"

    # The clash warning: not at all in a script, once in an interactive shell.
    rm -rf "${WORK}/xdg-data"
    out="$(run_zoxide "${sh}" 'z() { :; }')"
    [[ "${out}" != *"WARN: zoxide: 'z' is already defined"* ]] \
        && ok "${sh}: a clash is not reported by a non-interactive shell" \
        || fail "${sh}: clash reported by a non-interactive shell: ${out}"
    printf '%s\n' 'log_debug() { :; }; log_warn() { echo "WARN: $*"; }' '_wb_declare_availability() { :; }' \
        'z() { :; }' "WORKBENCH_SHELL='${sh}' source '${REPO_ROOT}/shell/zoxide.sh'" > "${WORK}/zoxide-i.sh"
    first="$(command env -i HOME="${HOME}" PATH="${WORK}/zbin:/usr/bin:/bin" ZLOG="${WORK}/zlog" XDG_DATA_HOME="${WORK}/xdg-data" \
        "$(command -v "${sh}")" -i "${WORK}/zoxide-i.sh" 2>/dev/null </dev/null)"
    second="$(command env -i HOME="${HOME}" PATH="${WORK}/zbin:/usr/bin:/bin" ZLOG="${WORK}/zlog" XDG_DATA_HOME="${WORK}/xdg-data" \
        "$(command -v "${sh}")" -i "${WORK}/zoxide-i.sh" 2>/dev/null </dev/null)"
    [[ "${first}" == *"WARN: zoxide: 'z' is already defined"* ]] \
        && ok "${sh}: an interactive shell reports the clash" \
        || fail "${sh}: no clash warning in an interactive shell: ${first}"
    [[ "${second}" != *"WARN: zoxide"* ]] \
        && ok "${sh}: the next interactive shell stays quiet" \
        || fail "${sh}: clash repeated: ${second}"
done

# ── 7. The installers ───────────────────────────────────────────────────────
PATH="${WORK}/bin:${WORK}/base"
: > "${CALL_LOG}"
mkdir -p "${WORK}/foreign"

# 7a. A copy workbench did not install is left alone: no elevation, no
#     package manager, no download.
clear_stubs
printf '#!/bin/sh\nexit 0\n' > "${WORK}/foreign/rg"
chmod +x "${WORK}/foreign/rg"
mkstub dnf 'echo "dnf $*" >> "'"${CALL_LOG}"'"'
mkstub curl 'echo "curl $*" >> "'"${CALL_LOG}"'"; exit 1'
: > "${OUTPUT_LOG}"
(
    PATH="${WORK}/foreign:${PATH}"
    WORKBENCH_OS=Linux WORKBENCH_DISTRO=rhel
    install-ripgrep
)
rc=$?
if [[ "${rc}" -eq 0 && ! -s "${CALL_LOG}" ]] \
    && grep -q "ripgrep is already installed (${WORK}/foreign/rg) — leaving it; workbench installs only its own copy" "${OUTPUT_LOG}"; then
    ok "install-ripgrep: an rg outside the package directories is left alone (returns 0, no dnf, no curl)"
else
    fail "install-ripgrep foreign copy: rc=${rc} calls=$(cat "${CALL_LOG}") log=$(cat "${OUTPUT_LOG}")"
fi

# 7b. What counts as ours.
bad=""
(WORKBENCH_OS=Linux; _shell_cli_is_ours ripgrep /usr/bin/rg)               || bad="${bad} /usr/bin/rg"
(WORKBENCH_OS=Linux; _shell_cli_is_ours tmux /usr/bin/tmux)                || bad="${bad} /usr/bin/tmux"
(WORKBENCH_OS=Linux; _shell_cli_is_ours ripgrep "${HOME}/.local/bin/rg")   || bad="${bad} ~/.local/bin/rg"
(WORKBENCH_OS=Linux; _shell_cli_is_ours tmux "${HOME}/.local/bin/tmux")    && bad="${bad} ~/.local/bin/tmux(should be foreign)"
(WORKBENCH_OS=Linux; _shell_cli_is_ours ripgrep "${HOME}/.cargo/bin/rg")   && bad="${bad} cargo rg(should be foreign)"
(WORKBENCH_OS=Linux; _shell_cli_is_ours ripgrep /usr/local/bin/rg)         && bad="${bad} /usr/local/bin/rg(should be foreign)"
mkstub brew 'echo "'"${WORK}"'/brewroot"'
(WORKBENCH_OS=Mac; _shell_cli_is_ours ripgrep "${WORK}/brewroot/bin/rg")   || bad="${bad} brew rg"
(WORKBENCH_OS=Mac; _shell_cli_is_ours ripgrep /usr/bin/rg)                 && bad="${bad} Mac /usr/bin/rg(should be foreign)"
[[ -z "${bad}" ]] && ok "_shell_cli_is_ours: package directories, Homebrew's bin and (for fallback tools) ~/.local/bin are ours" \
    || fail "_shell_cli_is_ours:${bad}"

# 7c. dig and lsof ship with macOS.
clear_stubs
mkstub dig
: > "${OUTPUT_LOG}"
(WORKBENCH_OS=Mac WORKBENCH_DISTRO=unknown install-dig)
rc=$?
[[ "${rc}" -eq 0 ]] && grep -q "dig ships with macOS" "${OUTPUT_LOG}" \
    && ok "install-dig on macOS: ships with macOS, nothing installed" \
    || fail "install-dig on macOS: rc=${rc} log=$(cat "${OUTPUT_LOG}")"

# 7d. Package routes call the right package manager, install and upgrade.
clear_stubs; : > "${CALL_LOG}"
mkstub dnf 'echo "dnf $*" >> "'"${CALL_LOG}"'"; printf "#!/bin/sh\nexit 0\n" > "'"${WORK}"'/bin/rg"; chmod +x "'"${WORK}"'/bin/rg"'
mkstub rpm 'exit 1'
(WORKBENCH_OS=Linux WORKBENCH_DISTRO=rhel install-ripgrep)
rc=$?
[[ "${rc}" -eq 0 && "$(cat "${CALL_LOG}")" == "dnf install -y ripgrep" ]] \
    && ok "install-ripgrep on rhel: dnf install -y ripgrep" \
    || fail "install-ripgrep on rhel: rc=${rc} calls=$(cat "${CALL_LOG}")"
clear_stubs; : > "${CALL_LOG}"
mkstub dnf 'echo "dnf $*" >> "'"${CALL_LOG}"'"'
mkstub rpm 'exit 0'
(WORKBENCH_OS=Linux; WORKBENCH_DISTRO=rhel; _shell_pkg_install_or_upgrade ripgrep)
[[ "$(cat "${CALL_LOG}")" == "dnf upgrade -y ripgrep" ]] \
    && ok "_shell_pkg_install_or_upgrade on rhel: an installed package is upgraded, not reinstalled" \
    || fail "rhel upgrade: $(cat "${CALL_LOG}")"
clear_stubs; : > "${CALL_LOG}"
mkstub apt-get 'echo "apt-get $*" >> "'"${CALL_LOG}"'"'
(WORKBENCH_OS=Linux; WORKBENCH_DISTRO=debian; _shell_pkg_install_or_upgrade fd-find)
[[ "$(cat "${CALL_LOG}")" == "apt-get update
apt-get install -y fd-find" ]] \
    && ok "_shell_pkg_install_or_upgrade on debian: apt-get update, then apt-get install -y" \
    || fail "debian install: $(cat "${CALL_LOG}")"
clear_stubs; : > "${CALL_LOG}"
mkstub pacman 'echo "pacman $*" >> "'"${CALL_LOG}"'"'
(WORKBENCH_OS=Linux; WORKBENCH_DISTRO=arch; _shell_pkg_install_or_upgrade bat)
[[ "$(cat "${CALL_LOG}")" == "pacman -S --needed --noconfirm bat" ]] \
    && ok "_shell_pkg_install_or_upgrade on arch: pacman -S --needed --noconfirm" \
    || fail "arch install: $(cat "${CALL_LOG}")"

# 7e. The binary route. A fixture archive with the binary in a subfolder, as
#     fd, bat and ripgrep ship it.
ARCHIVE_SRC="${WORK}/archive/zoxide-0.9.9-x86_64-unknown-linux-musl"
mkdir -p "${ARCHIVE_SRC}/completions"
printf '#!/bin/sh\necho zoxide 0.9.9\n' > "${ARCHIVE_SRC}/zoxide"
chmod +x "${ARCHIVE_SRC}/zoxide"
echo "not the binary" > "${ARCHIVE_SRC}/completions/zoxide"
FIXTURE_ARCHIVE="${WORK}/zoxide-0.9.9-x86_64-unknown-linux-musl.tar.gz"
tar -czf "${FIXTURE_ARCHIVE}" -C "${WORK}/archive" zoxide-0.9.9-x86_64-unknown-linux-musl
GOOD_SHA="$(sha256_of "${FIXTURE_ARCHIVE}")"
ASSET_URL="https://example.invalid/zoxide-0.9.9-x86_64-unknown-linux-musl.tar.gz"
api_json() {
    printf '{"tag_name": "v0.9.9", "assets": [{"digest": %s, "browser_download_url": "%s.sha256"}, {"digest": %s, "browser_download_url": "%s"}]}' \
        "null" "${ASSET_URL}" "$1" "${ASSET_URL}"
}
# curl stub: prints the canned API response from a file.
mkcurl() { mkstub curl 'cat "'"${WORK}"'/api.json"'; }

clear_stubs; mkcurl
mkstub dnf 'exit 1'     # no package: the route falls through to the release
mkstub rpm 'exit 1'
api_json "\"sha256:${GOOD_SHA}\"" > "${WORK}/api.json"
rm -rf "${HOME}/.local"
: > "${OUTPUT_LOG}"
(WORKBENCH_OS=Linux WORKBENCH_DISTRO=rhel WORKBENCH_ARCH=x86_64 install-zoxide) >/dev/null
[[ -x "${HOME}/.local/bin/zoxide" && "$("${HOME}/.local/bin/zoxide")" == "zoxide 0.9.9" ]] \
    && ok "binary route: the verified archive is unpacked and the binary (not the completion file) installed to ~/.local/bin" \
    || fail "binary route: $(ls -la "${HOME}/.local/bin" 2>&1) log=$(cat "${OUTPUT_LOG}")"

clear_stubs; mkcurl
mkstub dnf 'exit 1'
mkstub rpm 'exit 1'
api_json "null" > "${WORK}/api.json"
rm -rf "${HOME}/.local"
: > "${OUTPUT_LOG}"
(WORKBENCH_OS=Linux WORKBENCH_DISTRO=rhel WORKBENCH_ARCH=x86_64 install-zoxide) >/dev/null
rc=$?
[[ ! -e "${HOME}/.local/bin/zoxide" ]] && grep -q "no published SHA-256" "${OUTPUT_LOG}" \
    && ok "binary route: with no published SHA-256, nothing is installed" \
    || fail "binary route with no digest: rc=${rc} log=$(cat "${OUTPUT_LOG}")"

clear_stubs; mkcurl
mkstub dnf 'exit 1'
mkstub rpm 'exit 1'
api_json "\"sha256:$(printf '0%.0s' $(seq 1 64))\"" > "${WORK}/api.json"
rm -rf "${HOME}/.local"
(WORKBENCH_OS=Linux WORKBENCH_DISTRO=rhel WORKBENCH_ARCH=x86_64 install-zoxide) >/dev/null
[[ ! -e "${HOME}/.local/bin/zoxide" ]] \
    && ok "binary route: a SHA-256 that does not match installs nothing" \
    || fail "binary route installed a mismatching archive"

# A missing tar is named before anything is downloaded.
clear_stubs; mkcurl
mkstub dnf 'exit 1'
mkstub rpm 'exit 1'
api_json "\"sha256:${GOOD_SHA}\"" > "${WORK}/api.json"
rm -rf "${HOME}/.local"
: > "${OUTPUT_LOG}"; : > "${CALL_LOG}"
mv "${WORK}/base/tar" "${WORK}/base/tar.off"
hash -r    # bash remembers where it found tar earlier in this run
(WORKBENCH_OS=Linux WORKBENCH_DISTRO=rhel WORKBENCH_ARCH=x86_64 install-zoxide) >/dev/null
mv "${WORK}/base/tar.off" "${WORK}/base/tar"
grep -q "zoxide: tar is required to unpack zoxide-0.9.9-x86_64-unknown-linux-musl.tar.gz" "${OUTPUT_LOG}" \
    && ! grep -q '^download' "${CALL_LOG}" && [[ ! -e "${HOME}/.local/bin/zoxide" ]] \
    && ok "binary route: no tar on PATH: says so before downloading, installs nothing" \
    || fail "binary route without tar: log=$(cat "${OUTPUT_LOG}") calls=$(cat "${CALL_LOG}")"

# 7f. Tools with no fallback stop at the package.
clear_stubs; mkstub dnf 'exit 1'; mkstub rpm 'exit 1'
: > "${OUTPUT_LOG}"
(WORKBENCH_OS=Linux WORKBENCH_DISTRO=rhel WORKBENCH_ARCH=x86_64 install-btop) >/dev/null
rc=$?
[[ "${rc}" -ne 0 ]] && ok "install-btop: no package and no fallback: fails" || fail "install-btop returned 0 with no package"

# 7g. A non-Fedora RHEL host that lacks the package is told about EPEL.
clear_stubs
mkstub rpm 'exit 1'
mkstub dnf 'case "$1" in list) exit 1 ;; *) exit 1 ;; esac'
: > "${OUTPUT_LOG}"
(WORKBENCH_OS=Linux WORKBENCH_DISTRO=rhel WORKBENCH_DISTRO_ID=rocky install-btop) >/dev/null
grep -q "btop: not in the enabled repos — on RHEL, Rocky and Alma it comes from EPEL" "${OUTPUT_LOG}" \
    && ok "install-btop on Rocky without the package: says it comes from EPEL" \
    || fail "EPEL message missing: $(cat "${OUTPUT_LOG}")"
: > "${OUTPUT_LOG}"
(WORKBENCH_OS=Linux WORKBENCH_DISTRO=rhel WORKBENCH_DISTRO_ID=fedora install-btop) >/dev/null
grep -q "EPEL" "${OUTPUT_LOG}" \
    && fail "EPEL message on Fedora" \
    || ok "install-btop on Fedora: no EPEL message"

PATH="${SAVED_PATH}"
HOME="${REAL_HOME}"

echo
echo "==============================="
echo "Total OK/FAIL checks: ${check_no}, failed: ${FAILED}"
echo "==============================="
[[ "${FAILED}" -eq 0 ]]
