# Bash and zsh defaults

This page lists what workbench-shell sets in an interactive bash or zsh: history, completion, key bindings and a few conveniences. It also says how to change each one.

## The problem

A new machine's shell has weak defaults: history that vanishes, completion that does not forgive a capital letter, no way to edit a long command in your editor. These are small, but you notice them every day. workbench sets them once, the same way in each shell.

## How it works

The bash settings apply in bash. The zsh settings apply in zsh. Neither touches the other.

To change a setting, put your own line in `~/.config/workbench/local/settings.sh`. That file is read again after this module loads, so your line wins. The overrides file (`wb settings edit shell`) is read too early for these settings.

## Bash

| Setting | What it does |
|---|---|
| `histappend` | Appends to your history file when a shell exits, rather than overwriting it. |
| `checkwinsize` | Rechecks the window size after each command, so `LINES` and `COLUMNS` stay right after you resize. |
| `globstar` | `**` matches across folders. Needs bash 4. macOS's system bash ignores it silently. |
| `lesspipe` | Sets `LESSOPEN` and `LESSCLOSE` so `less` can show archives and PDFs. Only when `/usr/bin/lesspipe` exists. |
| bash-completion | Loads it from `/usr/share/bash-completion/bash_completion` or `/etc/bash_completion`, unless bash is in POSIX mode. |
| asdf completion | Loads `~/.asdf/completions/asdf.bash`, if that file exists. |

workbench does not set `HISTSIZE`, `HISTFILESIZE` or `HISTCONTROL` in bash. They stay as your system or you left them.

## zsh

### History

History is kept in `~/.zsh_history`, with room for 10000 lines in memory and in the file.

| Option | Effect |
|---|---|
| `appendhistory`, `sharehistory` | Every zsh you have open adds to the same history, as you go. |
| `hist_ignore_space` | A command that starts with a space is not saved. Useful for a command with a secret in it. |
| `hist_ignore_dups`, `hist_ignore_all_dups`, `hist_save_no_dups`, `hist_find_no_dups` | Repeated commands are saved once, and searching skips duplicates. |
| `hist_verify` | A history expansion such as `!!` is shown for you to check before it runs. |

### Completion

Tab completion is turned on, with a menu you move around with the arrow keys. Matching ignores case, and also accepts a partial word that starts after `.`, `_` or `-`. `kill` shows a process list.

The completion cache is rebuilt at most once a day, so shells start quickly. Folders that zsh considers insecure are skipped without asking.

### Key bindings

| Keys | What it does |
|---|---|
| Ctrl-X Ctrl-E | Edit the current command line in your editor. |
| Space | Expands history references such as `!!` as you type the space. |
| Ctrl-_ | Undo the last edit to the command line. |

With fzf installed, Ctrl-R, Ctrl-T and Alt-C are added. See [Navigation](navigation.md#fzf).

### Listing a folder when you enter it

After the working folder changes in your interactive zsh, workbench lists it with `ls -Alh` (`-AlhG` on macOS), with colour. It does not list your home folder, and it never lists inside a subshell or a command substitution, where the listing would be mixed into captured output. A `chpwd` hook of your own still runs.

To turn it off, remove the hook in `settings.sh`:

```zsh
chpwd_functions=(${chpwd_functions:#_shell_chpwd_list})
```

## Changing a setting

All of these are ordinary shell settings, so you change them the usual way, in `~/.config/workbench/local/settings.sh`:

```sh
HISTSIZE=50000            # zsh: more history in memory
SAVEHIST=50000            # zsh: and in the file
```

```zsh
unsetopt sharehistory     # zsh: keep each shell's history separate until it exits
```

## Related

- [zsh](zsh.md): installing zsh and its plugins.
- [Navigation](navigation.md): fzf's key bindings.
- [Editors](editors.md): which editor Ctrl-X Ctrl-E opens.
- [Reference](reference.md): the aliases for editing and reloading your rc files.
