#!/usr/bin/env bash
# shell/zoxide.sh — workbench-shell
# zoxide shell init (workbench-core D139). Registered at tier: tools,
# last, so its bash PROMPT_COMMAND hook lands after the prompt engines'.
# Self-guards on `command -v zoxide`.
#
# Commands: `z` to jump, `zi` to pick with fzf. Set ZOXIDE_CMD=cd in
# ~/.config/workbench/local/overrides/shell.sh to make `cd`/`cdi` use
# zoxide instead. Names already taken by an alias or function are left
# alone (D124): zoxide still learns directories, under its own
# __zoxide_z/__zoxide_zi names, and the clash is reported.

_wb_declare_availability zoxide z zi

if ! command -v zoxide &>/dev/null; then
    log_debug "zoxide: not installed — no init ('wb tools install zoxide')"
elif typeset -f __zoxide_z >/dev/null 2>&1; then
    # Already initialised by your own rc file or another setup (Omarchy's
    # bash config does this). A second init would add a second hook.
    log_debug "zoxide: already initialised — skipping"
else
    _wb_zoxide_cmd="${ZOXIDE_CMD:-z}"
    case "${_wb_zoxide_cmd}" in
        ""|[!abcdefghijklmnopqrstuvwxyz]*|*[!abcdefghijklmnopqrstuvwxyz0123456789_-]*)
            log_warn "zoxide: ZOXIDE_CMD='${_wb_zoxide_cmd}' isn't a usable command name — using z"
            _wb_zoxide_cmd="z"
            ;;
    esac

    # zoxide defines <cmd> and <cmd>i. A host alias or function of either
    # name wins (D124).
    _wb_zoxide_flag="cmd"
    for _wb_zoxide_name in "${_wb_zoxide_cmd}" "${_wb_zoxide_cmd}i"; do
        if builtin alias "${_wb_zoxide_name}" >/dev/null 2>&1 \
            || builtin typeset -f "${_wb_zoxide_name}" >/dev/null 2>&1; then
            _wb_zoxide_flag="no-cmd"

            # Core has no way for a module to report a clash on a name that
            # is not one of its aliases: workbench_alias_define records
            # into WORKBENCH_ALIAS_CLASHES, which is core's own state, and
            # this file does not write it. So the warning is shown here,
            # only in an interactive shell, and once: a marker file holding
            # the clashing name keeps it from repeating at every shell
            # start. A marker that cannot be read or written is skipped, and
            # the warning then repeats.
            if [[ $- == *i* ]]; then
                _wb_zoxide_seen_file="${XDG_DATA_HOME:-${HOME}/.local/share}/workbench/zoxide-clash.seen"
                _wb_zoxide_seen=""
                { IFS= read -r _wb_zoxide_seen < "${_wb_zoxide_seen_file}"; } 2>/dev/null
                if [[ "${_wb_zoxide_seen}" != "${_wb_zoxide_name}" ]]; then
                    log_warn "zoxide: '${_wb_zoxide_name}' is already defined in this shell — leaving it; zoxide is set up without its ${_wb_zoxide_cmd}/${_wb_zoxide_cmd}i commands"
                    {
                        mkdir -p "${_wb_zoxide_seen_file%/*}" \
                            && printf '%s\n' "${_wb_zoxide_name}" > "${_wb_zoxide_seen_file}"
                    } 2>/dev/null
                fi
                unset _wb_zoxide_seen_file _wb_zoxide_seen
            else
                log_debug "zoxide: '${_wb_zoxide_name}' is already defined in this shell — leaving it; zoxide is set up without its ${_wb_zoxide_cmd}/${_wb_zoxide_cmd}i commands"
            fi
            break
        fi
    done

    case "${WORKBENCH_SHELL}" in
        bash|zsh)
            # Captured, then evaluated only when there is output (fzf.sh's
            # reasoning, D94). Two explicit calls rather than one unquoted
            # flag string: zsh does not word-split a variable.
            if [[ "${_wb_zoxide_flag}" == "no-cmd" ]]; then
                _wb_zoxide_init="$(zoxide init --no-cmd "${WORKBENCH_SHELL}" 2>/dev/null)"
            else
                _wb_zoxide_init="$(zoxide init --cmd "${_wb_zoxide_cmd}" "${WORKBENCH_SHELL}" 2>/dev/null)"
            fi
            if [[ -n "${_wb_zoxide_init}" ]]; then
                eval "${_wb_zoxide_init}"
            fi
            ;;
        *)
            log_warn "zoxide: unsupported shell '${WORKBENCH_SHELL}' — skipping init"
            ;;
    esac
    unset _wb_zoxide_cmd _wb_zoxide_flag _wb_zoxide_name _wb_zoxide_init
fi
