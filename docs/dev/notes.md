# Design notes

Internals and interfaces for people changing workbench-shell. These notes are not published to users, and are the only place decision numbers and Core API names appear. The user pages are in [`docs/`](../).

## Prompt-engine election and ownership

workbench-core's loader has no prompt-engine logic of its own (architecture principle 4). Each engine file is self-electing:

- `shell/omp.sh` proceeds if `oh-my-posh` is on `PATH`, and always wins when present.
- `shell/starship.sh` no-ops if `oh-my-posh` is present, otherwise proceeds if `starship` is on `PATH`.
- `shell/omz.sh` no-ops if either of the others is present, otherwise proceeds in zsh when `~/.oh-my-zsh` exists.

The manifest lists them in priority order, so within this module's `tier: tools` they are sourced in that order. The guards make the outcome correct whatever the load order.

A winner exports `WORKBENCH_PROMPT_ENGINE` (informational) and `WORKBENCH_PROMPT_SET=true`. The second is the Core API prompt-ownership contract in `contracts/core-api.md`: the loader skips its own fallback prompt when it is set. The loader also skips the fallback when `PROMPT_COMMAND` (bash) or `precmd_functions` (zsh) is already non-empty at load time. A bare custom `PS1` with nothing behind it is not detected (D64). That is why `set-prompt-engine none` in bash can still end with the fallback `PS1`, and why the user docs point at `settings.sh`, which core reads again after the fallback.

`WORKBENCH_OVERRIDE_PROMPT_ENGINE` is the override (D48). A forced engine that is not installed logs a warning and falls through to no engine, never back to the election. Only `starship.sh` checks whether its hook is already registered (`_wb_prompt_hook_registered starship_precmd`). `omp.sh` and `omz.sh` do not.

## Why preferences live in an overrides file

This module's deployed files sit inside an immutable per-sync snapshot (`${XDG_DATA_HOME}/workbench/modules/shell/current/`; architecture principle 6, D16). An edit made in place is discarded on the next sync, and would corrupt the sync engine's manifest-hash tracking until then.

workbench-precursor's `set-omp-theme-permanent` used to edit `tools/omp.sh` with `sed -i`, back when that file was a real persistent path in a single git clone. That cannot work here. The function now writes `export OMP_THEME=...` into the module's overrides file (`overrides_src: shell/overrides.sh`, D48), which core deploys once to `~/.config/workbench/local/overrides/<name>.sh` and never touches again.

`shell/preferences.sh` holds the shared writers, `_shell_override_set` and `_shell_override_unset`. They replace or append an `export VAR="value"` line, leave a commented example alone, and pass names and values to `awk` through the environment so that `&` and backslashes are kept as typed. `set-prompt-engine` and `set-omp-theme-permanent` both use them.

`<name>` in the file name is the name the module is registered under, which is not always `shell`. Core files the module at `<modules dir>/<name>/current/...` and gives sourced files no variable holding `<name>`. `preferences.sh` and `installers.sh` therefore read it from their own path, and fall back to `shell` for any other shape, such as a developer checkout.

## Layers and whole files

`tmux.conf` and `vimrc` are layers (D82): core adds a marked block to the user's own file that includes the module's copy. The block is placed where the user's settings override it. The other two files, `starship.toml` and `direnv.toml`, are whole-file deploys (D81), because neither tool can include another config file. `tmux-plugins.conf` is a normal file in `files/` that the user's own config sources. It is not a layer, so core does not know about it.

`direnv.toml` ships `[whitelist]` commented out because direnv does not expand `~`, and core has no manifest-level templating to substitute the real home folder at deploy time. The precursor rendered `projects_base_expanded` through Ansible. That mechanism is gone.

## Aliases yield

Every alias goes through `workbench_alias_define` (Core API 1.10, D124). A name that is already an alias or function, and that workbench did not set, is left alone. The loader reports it once, and `wb status` lists it. `tmux-reload` is a function, so it yields by hand: it is defined when no alias or function of the name exists, or when it is the function this file defined earlier in the shell (`_SHELL_TMUX_RELOAD_OURS`). It also removes 0.7.x's alias of the same name, but only if workbench defined it or its text matches 0.7.x's.

Each `workbench_alias_define` call must start its line, inside an `if` block where conditional, not after `&&`. Core's listings find a name only at the start of a line. For the same reason the availability declarations (`_wb_alias_availability`, `_wb_declare_availability`) are read statically from the file. They say what a name needs. They do not change whether it is defined.

## Duplicated plugin path list

`shell/zsh-plugins.sh` and `shell/installers.sh` both carry `_zsh_plugin_path`, with the same search order. `zsh-plugins.sh` returns early outside zsh, and `wb tools` runs installers in bash, so the installer cannot reuse the zsh file's copy. Change both together.

## Interface with other modules

- **workbench-git.** `direnv-init-project` recognises a `.envrc` generated by workbench-git by its first-line prefix `# Generated by workbench-git`. It must stay in step with `_GIT_ENVRC_MARKER_PREFIX` in workbench-git's `shell/git.sh`. `shell/direnv.sh` skips its hook when `_direnv_hook` is already registered, which is how workbench-git's hook takes precedence (D83).
- **workbench-ssh.** The `sshhosts` alias runs `list-ssh-hosts` when that function exists.
- **workbench-distro.** On macOS, installers name `wb tools install brew` only when core's tool registry has a `brew` entry (`workbench_tools_lookup`), and link brew.sh otherwise.
- **The getter.** `register.getters[]` declares `get-shell-functions`, built by core's getter. The hand-written getter read `${BASH_SOURCE[0]}`, which zsh does not set, and printed `(none)` in zsh. It was removed.

## Decisions referred to

D16 and principle 6 (immutable snapshot), D48 (overrides file), D64 (fallback prompt limits), D81 and D82 (whole files and layers), D83 (direnv hook), D94 (guarded evals), D107 (login shell check), D110 (do not override what was there first), D124 (aliases yield) and D139 (the everyday CLI tools). The full text is in workbench-core's `docs/decisions-log.md`.
