# zsh

This page covers installing zsh, making it your login shell, and the two plugins workbench-shell loads. [Bash and zsh defaults](interactive.md) lists what workbench sets once you are in zsh.

## The problem

You want zsh, and it takes more than one step. You install it, then tell the system it is your login shell, and then you add the plugins that make it pleasant. Some of those steps need root, and one of them does not take effect until you log in again.

## How it works

Three separate installers, each doing one job:

| Command | What it does |
|---|---|
| `wb tools install zsh` | Installs zsh from your system's package manager (Homebrew on macOS). |
| `wb tools install zsh-default-shell` | Makes zsh your login shell. |
| `wb tools install zsh-plugins` | Installs autosuggestions and syntax highlighting. |

They are separate because they have different consequences. Installing zsh changes nothing about how you log in. Changing your login shell does. Plugins do nothing outside zsh.

Package installs run as root, through `sudo`, or through `run0` when `sudo` is not available to you. [Tools](tools.md) lists each installer and what it checks.

## Walkthrough

```sh
wb tools install zsh
wb tools install zsh-default-shell
wb tools install zsh-plugins
```

Then log out of your desktop session and back in. Closing and reopening a terminal is not enough.

To try zsh before you commit, run `zsh` from bash. It starts zsh, and `exit` returns you to bash. workbench loads in it through the loader line in `~/.zshrc`.

### Making zsh your login shell

`zsh-default-shell` downloads nothing. It does two things:

1. If zsh is not listed in `/etc/shells`, it adds it. This needs root, so it runs that step through `sudo` or `run0`.
2. It runs `chsh -s` for your user. `chsh` may ask for your password.

**It takes effect at your next login, not in a new terminal.** Your session's `SHELL` variable is set when you log in, and keeps its old value until you log in again. The installer reads the system's own record of your login shell, not `SHELL`, so running it again after `chsh` reports that zsh is already your login shell and tells you to log out and back in.

To go back to bash, run `chsh -s "$(command -v bash)"` and log in again.

## zsh plugins

Two plugins, both from the zsh-users project:

- **zsh-autosuggestions** shows a grey suggestion from your history as you type. Press the right arrow to accept it.
- **zsh-syntax-highlighting** colours the command line as you type, so a mistyped command shows before you press Enter.

`wb tools install zsh-plugins` tries your package manager first (`zsh-autosuggestions` and `zsh-syntax-highlighting`, or Homebrew on macOS). If that cannot be done, it runs `git clone --depth=1` for each plugin into `~/.local/share/zsh/plugins/` (or under `XDG_DATA_HOME`). **Nothing verifies the cloned code.** It comes from each repository's default branch over HTTPS. [Tools](tools.md#zsh-plugins) repeats this with the other installers.

### Where workbench looks

When zsh starts, workbench loads each plugin from the first of these places that has it:

1. `~/.zsh/<plugin>/` (a copy you put there yourself)
2. `~/.local/share/zsh/plugins/<plugin>/` (the `git clone` fallback)
3. `/usr/share/<plugin>/` (dnf, apt, zypper)
4. `/usr/share/zsh/plugins/<plugin>/` (Arch)
5. Homebrew's `share/<plugin>/`, then `/usr/local/share/<plugin>/`
6. `~/.oh-my-zsh/custom/plugins/<plugin>/`

A plugin that is not found is skipped silently. `wb tools list --status` shows whether both are found.

Syntax highlighting is loaded last, on purpose. It wraps the keyboard widgets that completion and autosuggestions set up, and loading it earlier breaks both.

### Settings

Autosuggestions use a light-grey suggestion colour (`fg=#c6c6c6`) and look in your history first, then in completions. To change either, set `ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE` or `ZSH_AUTOSUGGEST_STRATEGY` in `~/.config/workbench/local/settings.sh`. Not in the overrides file: this module sets both after the overrides file is read, and only `settings.sh` is read again afterwards.

## oh-my-zsh and your `~/.zshrc`

oh-my-zsh is a prompt and plugin framework, covered in [Prompt](prompt.md). `wb tools install oh-my-zsh` installs it without touching `~/.zshrc`, because workbench's loader lives there, and this module loads oh-my-zsh itself. It does not change your login shell either. It needs zsh to be installed first.

## Files and undoing it

| What | Where | Notes |
|---|---|---|
| Login shell | The system's account record | `chsh -s` changes it back. |
| `/etc/shells` | System | zsh is added if missing. Nothing removes it. |
| Cloned plugins | `~/.local/share/zsh/plugins/` | Yours to delete. |
| Packaged plugins | `/usr/share/...` | Removed with your package manager. |

## Related

- [Prompt](prompt.md): oh-my-zsh and the other prompt engines.
- [Bash and zsh defaults](interactive.md): history, completion and keys in zsh.
- [Tools](tools.md): each zsh installer and what it checks.
