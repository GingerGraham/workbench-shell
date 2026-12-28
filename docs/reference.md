# Reference

Every function, alias, installer, setting and file this module provides. Each entry links to the page that explains it.

## Functions

| Function | What it does | Explained in |
|---|---|---|
| `set-prompt-engine <omp\|starship\|omz\|none\|auto>` | Saves your prompt engine choice, or removes it. | [Prompt](prompt.md#choosing-an-engine) |
| `omp-themes` | Lists oh-my-posh themes, drawn as previews. Only while oh-my-posh is the engine in use. | [Prompt](prompt.md#oh-my-posh) |
| `set-omp-theme <theme>` | Switches oh-my-posh theme in this shell only. Same condition. | [Prompt](prompt.md#oh-my-posh) |
| `set-omp-theme-permanent <theme>` | Switches theme now and saves it in your overrides file. Same condition. | [Prompt](prompt.md#oh-my-posh) |
| `edit-starship-config` | Opens `starship.toml` in `EDITOR`. Defined while starship is installed. | [Editors](editors.md#edit-starship-config-and-edit-direnv-config) |
| `edit-direnv-config` | Opens `direnv.toml` in `EDITOR`. | [Editors](editors.md#edit-starship-config-and-edit-direnv-config) |
| `direnv-init-project [path]` | Writes a starter `.envrc` (or `.envrc.local`) in `path`, or the current folder. | [direnv](direnv.md#direnv-init-project) |
| `tmux-reload` | Reloads your tmux config. Defined while tmux is installed. | [tmux and vim](tmux-vim.md#commands) |
| `get-public-ip` | Prints your public IPv4 and IPv6 addresses. | [Aliases](aliases.md#get-public-ip) |
| `get-python-versions` | Lists the Python 3 programs in `/usr/bin` and `/usr/local/bin`. | [Aliases](aliases.md#get-python-versions) |

`z` and `zi` come from zoxide when it is installed. See [Navigation](navigation.md#zoxide).

## Aliases

An alias is skipped when you already have an alias or function of that name. [Aliases](aliases.md#how-it-works) explains how.

### Always defined

| Alias | Runs |
|---|---|
| `lsa` | `ls -Alhi`: all entries, long format, human-readable sizes, inode numbers. Colour where `ls` supports it. |
| `lsr` | `ls -Alhitr`: the same, sorted by time with the oldest first. |
| `dirsize` | `du -sh` |
| `cls` | `clear` |
| `sshclear` | `ssh-add -D`. **Removes every key from the running ssh-agent.** Needs `ssh-add`. |
| `sshhosts` | `list-ssh-hosts` when workbench-ssh is installed, otherwise `grep -E "^Host\s" ~/.ssh/config`. |

`lsa` and `lsr` call the real `ls`, whatever alias you have for it.

### Defined when a tool or platform is present

| Alias | Runs | Defined when |
|---|---|---|
| `routeprint`, `printrt` | `ip route` | `ip` (iproute2) is installed, on Linux |
| | `netstat -rn` | on macOS, or when only `netstat` is installed |
| `cat` | `bat -p`, or `batcat -p` | `bat` or `batcat` is installed |
| `bat` | `batcat` | `batcat` is installed (Debian and Ubuntu) |
| `fd` | `fdfind` | `fdfind` is installed and no other `fd` command exists |
| `top` | `btop`, or `htop` | `btop` or `htop` is installed, in that order |
| `python` | `python3` | `python3` is installed |
| `pip` | `pip3` | `pip3` is installed |
| `battery` | `acpi -bi` | `acpi` is installed |
| `power` | `acpi -a` | `acpi` is installed |
| `tmux-new` | `tmux new-session -s main` | tmux is installed |
| `tmux-attach` | `tmux attach-session -t main` | tmux is installed |
| `code` | `code-insiders` | `code-insiders` is installed and stable VS Code (`code`) is not |
| `copy`, `clip` | `wl-copy` | `wl-copy` is installed (Wayland) |
| `explorer` | `nautilus --browser &` | `nautilus` is installed |
| `nordc` | `nordvpn connect` | `nordvpn` is installed |
| `nordd` | `nordvpn disconnect` | `nordvpn` is installed |
| `matrix` | `cmatrix -abs` | `cmatrix` is installed |
| `solarized` | `it2profile -s Solarized` | `it2profile` (iTerm2 shell integration) is installed |
| `black` | `it2profile -s Black` | same |
| `smooth` | `it2profile -s Smooth` | same |
| `aliases` | `get-functions` | always in practice: `get-functions` comes from workbench |
| `reset-shell`, `rs` | `clear && get-functions --no-pager --no-aliases` | same |
| `installers` | `wb tools list` | `wb` is on your `PATH` |

### zsh only

| Alias | Runs |
|---|---|
| `zshconfig` | `${VISUAL:-vim} ~/.zshrc` |
| `zshreload` | `exec zsh`: replaces the shell with a new one |
| `zshsource` | `source ~/.zshrc`: re-reads the file, keeping your session |
| `history` | `history 1`: the whole history, not the last 16 |

### bash only

| Alias | Runs |
|---|---|
| `bashconfig` | `${VISUAL:-vim} ~/.bashrc` |
| `bashreload` | `exec bash` |
| `bashsource` | `source ~/.bashrc` |

## Installers

All run through `wb tools install <name>`. How each is checked is in [Tools](tools.md#what-each-installer-checks).

| Installer | Installs |
|---|---|
| `oh-my-posh` | The oh-my-posh prompt engine. |
| `starship` | The starship prompt engine. |
| `oh-my-zsh` | The oh-my-zsh framework in `~/.oh-my-zsh`, leaving `~/.zshrc` alone. |
| `zsh` | zsh. |
| `zsh-default-shell` | Makes zsh your login shell. Takes effect at the next login. |
| `zsh-plugins` | `zsh-autosuggestions` and `zsh-syntax-highlighting`. |
| `direnv` | direnv. |
| `fzf` | fzf, version 0.48.0 or newer. |
| `neovim` | Neovim from the upstream release, to `~/.local/opt`. |
| `zoxide` | zoxide. |
| `fd` | fd (`fdfind` on Debian and Ubuntu). |
| `bat` | bat (`batcat` on Debian and Ubuntu). |
| `ripgrep` | ripgrep (the `rg` command). |
| `btop` | btop. |
| `tmux` | tmux. |
| `dig` | `dig`, from the DNS utilities package. |
| `lsof` | `lsof`. |

## Settings

Set these in `~/.config/workbench/local/overrides/shell.sh` (`wb settings edit shell`), or in `settings.sh`. A setting in `settings.sh` wins.

| Name | Default | Effect | Where to set it |
|---|---|---|---|
| `WORKBENCH_OVERRIDE_PROMPT_ENGINE` | none | Forces `omp`, `starship` or `omz`. Any other value starts no engine. `set-prompt-engine` writes it. | Overrides |
| `OMP_THEME` | `atomic` | oh-my-posh theme name. | Overrides |
| `ZSH_THEME` | `jonathan` | oh-my-zsh theme name. | Overrides |
| `plugins` | `aliases git kubectl terraform` | oh-my-zsh plugin list. Yours replaces the default. | Overrides |
| `STARSHIP_CONFIG` | `~/.config/starship.toml` | Which file starship reads, and `edit-starship-config` opens. | Overrides |
| `VISUAL` | elected: VS Code, Neovim, then Vim | The editor for tools that want a full-screen one. | Overrides |
| `EDITOR` | `vim` | The editor for tools that read only `EDITOR`. | Overrides |
| `PAGER` | `less` | The pager. | Overrides |
| `LESS` | `-R` | Options for `less`. | Overrides |
| `BAT_THEME` | `Visual Studio Dark+` | bat's colour theme. Set only when bat is installed. | Overrides |
| `ZOXIDE_CMD` | `z` | `cd` makes `cd` and `cdi` use zoxide. | Overrides |
| `FZF_DEFAULT_OPTS` | `--height 40% --layout=reverse --border` | fzf's look. | Overrides |
| `FZF_DEFAULT_COMMAND` | `fd --type f --hidden --follow --exclude .git` | Where fzf's file list comes from. Set only when fd is installed. | Overrides |
| `FZF_CTRL_T_COMMAND` | the same as `FZF_DEFAULT_COMMAND` | The Ctrl-T list. | Overrides |
| `FZF_ALT_C_COMMAND` | `fd --type d --hidden --follow --exclude .git` | The Alt-C list. | Overrides |
| `FZF_CTRL_T_OPTS` | a `bat` preview | Ctrl-T's preview pane. Set only when bat is installed. | Overrides |
| `HISTSIZE`, `SAVEHIST` | `10000` | zsh history length, in memory and in `~/.zsh_history`. | `settings.sh` |
| `ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE` | `fg=#c6c6c6` | Colour of the autosuggestion. | `settings.sh` |
| `ZSH_AUTOSUGGEST_STRATEGY` | history, then completion | Where autosuggestions come from. | `settings.sh` |
| `DIRENV_LOG_FORMAT` | empty | direnv's log line format. Empty hides the loading lines. | `settings.sh` |
| `ZDOTDIR` | `~` | Where zsh keeps its completion cache. | Your environment |

Settings marked `settings.sh` are assigned after the overrides file is read, so only `settings.sh` can change them. The installers read no settings of their own.

## Files

| File | Where | Owner | Do updates touch it? |
|---|---|---|---|
| `shell.sh` | `~/.config/workbench/local/overrides/shell.sh` | You | Never. Deployed once, with every line commented out. |
| tmux block | top of your tmux config | workbench | Rewritten inside the block. Your lines outside it are never changed. |
| vim block | top of your vimrc | workbench | Same. |
| `tmux.conf`, `vimrc`, `tmux-plugins.conf` | `~/.local/share/workbench/modules/shell/current/files/` | workbench | Replaced on every update. Do not edit. |
| `starship.toml` | `~/.config/starship.toml` | You, once you edit it | Updated while you have not edited it. Never once you have. |
| `direnv.toml` | `~/.config/direnv/direnv.toml` | You, once you edit it | The same. |
| `zoxide-clash.seen` | `~/.local/share/workbench/zoxide-clash.seen` | workbench | Remembers which clashing name zoxide already reported. |
| `nvim.pre-workbench.bak` | `~/.local/bin/` | You | Only written if the Neovim installer moved a stray file aside. |

For a file marked "once you edit it", `wb files status shell` shows where it stands. `wb files diff`, `use` and `restore` compare, replace and put back your copy. The overrides file is not covered by `wb files use shell all`.

Your own tmux and vim files, `.bashrc`, `.zshrc` and prompt are not replaced. [Using workbench alongside an existing shell setup](https://github.com/GingerGraham/workbench-core/blob/main/docs/guide/existing-setups.md) covers how the two coexist.

## Related

- [Prompt](prompt.md), [Editors](editors.md), [tmux and vim](tmux-vim.md), [Navigation](navigation.md), [direnv](direnv.md), [zsh](zsh.md), [Bash and zsh defaults](interactive.md), [Aliases](aliases.md) and [Tools](tools.md).
