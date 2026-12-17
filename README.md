# workbench-shell

A ready-made shell for bash and zsh: a prompt, sensible editor and pager defaults, fast directory jumping and file search, tmux and vim defaults, direnv, and about forty short aliases. Each part is optional and switches itself on only when its tool is installed.

## Why use it

- You want a good prompt without wiring it up. Install oh-my-posh, starship or oh-my-zsh, and workbench starts the best one it finds.
- You want `z proj` to jump to a project folder and Ctrl-R, Ctrl-T and Alt-C to search history, files and directories.
- You want the same tmux and vim defaults on every machine, while your own settings stay in charge.
- You want direnv hooked in once, without double hooks if something else already did it.
- You want one command to install the shell tools, with each download checked where the project publishes a way to check it.
- You already have a shell setup. This module changes only what it says it changes, and skips names you have already defined.

## Install

```sh
wb add shell
```

It needs workbench-core only. The `workstation` bundle includes it. [Getting started](https://github.com/GingerGraham/workbench-core/blob/main/docs/guide/getting-started.md) in the core guide covers installing core and adding modules.

## Quick start

```sh
wb tools install starship zoxide fzf direnv   # pick the tools you want
wb reload                                     # start the prompt and the integrations
set-prompt-engine starship                    # optional: make the choice permanent
z projects                                    # jump to a folder you have visited
```

`wb functions` shows everything this module defines, and lists the commands that are waiting for a tool.

## What it does

### Prompt
Three prompt engines are supported: oh-my-posh, starship and oh-my-zsh. If more than one is installed, the first of that list wins. `set-prompt-engine` forces one, turns the prompt engine off, or hands the choice back. [Prompt](docs/prompt.md) covers themes too.

### Editors and pager
`VISUAL` is picked from VS Code, Neovim or Vim, and `EDITOR`, `PAGER` and `BAT_THEME` get defaults. Anything you set yourself wins. [Editors](docs/editors.md) has the order.

### tmux and vim
workbench adds one marked block to the top of your own tmux config and vimrc. Your settings sit below it and win. If you have no tmux config or vimrc, workbench asks before adding its defaults and shows what they change: `wb files resolve shell vimrc use|keep` answers later, and `tmux.conf` works the same. The tmux plugins are a separate, optional step. [tmux and vim](docs/tmux-vim.md) explains both.

### Navigation
zoxide gives you `z` and `zi`. fzf gives you key bindings for history, files and directories, and fd and bat make them faster and prettier. [Navigation](docs/navigation.md) covers the defaults and what they change.

### direnv
direnv loads a project's `.envrc` when you enter the folder. This module hooks it into your shell, ships a `direnv.toml`, and scaffolds a starter `.envrc`. [direnv](docs/direnv.md) covers all three.

### zsh
Install zsh, make it your login shell, and add autosuggestions and syntax highlighting. [zsh](docs/zsh.md) explains each step, and [Bash and zsh defaults](docs/interactive.md) lists what workbench sets once you are in.

### Aliases and tools
[Aliases](docs/aliases.md) explains how aliases yield to yours and which ones depend on a tool. [Tools](docs/tools.md) lists every installer and how each download is checked.

## Guides

| Page | Read it when | In the shell |
|---|---|---|
| [Prompt](docs/prompt.md) | You want to pick, force or theme a prompt | `wb module docs shell prompt` |
| [Editors](docs/editors.md) | `VISUAL`, `EDITOR` or `PAGER` is not what you expect | `wb module docs shell editors` |
| [tmux and vim](docs/tmux-vim.md) | You want the defaults, the plugins, or neither | `wb module docs shell tmux-vim` |
| [Navigation](docs/navigation.md) | You are setting up `z`, fzf, fd or bat | `wb module docs shell navigation` |
| [direnv](docs/direnv.md) | A project needs its own environment | `wb module docs shell direnv` |
| [zsh](docs/zsh.md) | You are moving to zsh | `wb module docs shell zsh` |
| [Bash and zsh defaults](docs/interactive.md) | You want to know what history, completion and keys are set | `wb module docs shell interactive` |
| [Aliases](docs/aliases.md) | An alias is missing, or is not yours | `wb module docs shell aliases` |
| [Tools](docs/tools.md) | You are installing a tool, or want to know what a download checks | `wb module docs shell tools` |
| [Reference](docs/reference.md) | You want every function, alias, installer, setting and file | `wb module docs shell reference` |
| [Upgrading](docs/upgrading.md) | You are coming from 0.7.x | `wb module docs shell upgrading` |

## Works with

- [workbench-git](https://github.com/GingerGraham/workbench-git): per-project `gh` and `glab` logins need direnv. [CLI contexts](https://github.com/GingerGraham/workbench-git/blob/main/docs/cli-contexts.md) explains the setup, and [direnv](docs/direnv.md) here covers installing it.
- [workbench-ssh](https://github.com/GingerGraham/workbench-ssh): `sshhosts` lists your hosts through its `list-ssh-hosts`.
- [workbench-distro](https://github.com/GingerGraham/workbench-distro): on macOS, the installers here use Homebrew, and `wb tools install brew` comes from that module.

Core's [existing setups](https://github.com/GingerGraham/workbench-core/blob/main/docs/guide/existing-setups.md) guide covers using workbench next to a shell setup you already have.

## Requirements

Needs workbench-core only. Every tool is optional: oh-my-posh, starship or oh-my-zsh for a prompt, and direnv, fzf, zoxide, fd, bat, tmux and neovim for the rest. Without one, its aliases and functions are not defined, and `wb functions` lists them under "available once tooling is installed".

## Working on this module

[CONTRIBUTING.md](CONTRIBUTING.md), [CHANGELOG.md](CHANGELOG.md), [SECURITY.md](SECURITY.md) and [docs/dev/](docs/dev/notes.md).
