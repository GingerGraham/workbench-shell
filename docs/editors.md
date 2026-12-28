# Editors and pager

This page covers how `VISUAL`, `EDITOR`, `PAGER` and `BAT_THEME` get their values, how to change them, and the two commands that open this module's config files.

## The problem

Git, `crontab`, `less` and many other tools open "your editor" by reading `VISUAL` or `EDITOR`. If neither is set, you get whatever the tool defaults to, often nano or vi. If you install VS Code on a desktop and Neovim on a server, you do not want to set them by hand on each machine.

## How it works

workbench-shell sets the variables at the start of each shell, in this order. The first rule that applies wins.

`VISUAL`:

1. **You already set it.** Whatever `VISUAL` holds is kept: from your environment, your overrides file or `settings.sh`.
2. **You set only `EDITOR`.** `VISUAL` becomes the same as `EDITOR`. A host that sets only `EDITOR` means "this is my editor", and choosing a different `VISUAL` would make git and crontab open something else.
3. **A desktop session with VS Code.** In a graphical session (`DISPLAY` or `WAYLAND_DISPLAY` is set, or you are on macOS), `code --wait` if stable VS Code is installed, otherwise `code-insiders --wait`. The `--wait` flag makes the editor block until you close the file, which git needs.
4. **Neovim**, if `nvim` is installed. It is checked whether or not you are in a graphical session.
5. **Vim.**

`EDITOR` is whatever you already had, or `vim`. It is not taken from `VISUAL`. A tool that reads only `EDITOR` therefore opens Vim even when `VISUAL` is VS Code.

Other variables, each set only when you have not set it:

| Variable | Default | Notes |
|---|---|---|
| `PAGER` | `less` | |
| `LESS` | `-R` | Lets `less` show colour. |
| `BAT_THEME` | `Visual Studio Dark+` | Set only when `bat` or `batcat` is installed. |

## Changing them

Set the variable in your overrides file. `VISUAL` needs nothing more: setting it there wins outright, whether or not the editor you name is the one the order above would pick.

```sh
wb settings edit shell        # opens ~/.config/workbench/local/overrides/shell.sh
```

```sh
export VISUAL="nvim"
export EDITOR="nvim"
export BAT_THEME="Nord"
```

Open a new shell, or run `wb reload`, to apply it. Settings you put in `~/.config/workbench/local/settings.sh` win over the overrides file.

## Commands

### edit-starship-config and edit-direnv-config

Both open one of this module's config files in your editor.

```sh
edit-starship-config      # ~/.config/starship.toml, or the file STARSHIP_CONFIG names
edit-direnv-config        # ~/.config/direnv/direnv.toml
```

They use `EDITOR`, and `vi` if `EDITOR` is empty. They do not use `VISUAL`. `edit-starship-config` exists only while starship is installed. `edit-direnv-config` is always defined, and `wb functions` lists it as available once direnv is installed.

Both files are whole-file copies that follow the module until you edit them. [Reference](reference.md#files) says what that means.

## Related

- [Prompt](prompt.md): `starship.toml` and what it shows.
- [direnv](direnv.md): `direnv.toml`.
- [Navigation](navigation.md): `bat` and its theme.
- [Reference](reference.md): every variable this module reads.
