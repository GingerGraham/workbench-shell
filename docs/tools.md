# Tools

This page covers the installers this module provides, what each one runs, and how each download is checked. Read the checking rules before you install something you do not already trust.

## The problem

A shell setup needs a dozen small tools, and each one installs differently on Fedora, Debian, Arch and macOS. Some come as a distro package. Some only come as a script on the project's website, or a tarball on GitHub. You want one command that does the right thing for your system, and that says plainly what it ran and what it could not check.

## Commands

Installers run through `wb tools`. [Commands](https://github.com/GingerGraham/workbench-core/blob/main/docs/guide/commands.md#wb-tools) in the core guide explains the command itself.

```sh
wb tools list --status            # every installer, and whether the tool is already installed
wb tools install starship         # install one tool
wb tools install zoxide fzf fd    # install several
wb tools upgrade fzf              # upgrade one that is already installed
installers                        # shorthand for wb tools list
```

Running an installer again upgrades the tool. Nothing is installed unless you ask.

This module provides 17 installers:

| Group | Installers |
|---|---|
| Prompts | `oh-my-posh`, `starship`, `oh-my-zsh` |
| zsh | `zsh`, `zsh-default-shell`, `zsh-plugins` |
| Shell tools | `direnv`, `fzf`, `zoxide`, `fd`, `bat`, `ripgrep` |
| Editor and terminal | `neovim`, `tmux`, `btop` |
| Network | `dig`, `lsof` |

## What each installer checks

"Unverified" means that nothing checks the content you download. "Checked" means it is compared with the SHA-256 digest GitHub publishes for that release file, and the installer stops without one: no published SHA-256, no install.

| Installer | Linux | macOS |
|---|---|---|
| `oh-my-posh` | Upgrades with `oh-my-posh upgrade` when installed. Otherwise runs oh-my-posh's own install script (`ohmyposh.dev/install.sh`), **unverified**. | Homebrew (the `jandedobbeleer/oh-my-posh` tap). Without Homebrew, the install script, **unverified**. |
| `starship` | Runs starship's own install script (`starship.rs/install.sh`), **unverified**, into `~/.local/bin`. Running it again updates. | Homebrew |
| `oh-my-zsh` | Runs oh-my-zsh's own install script (`tools/install.sh` from its `master` branch), **unverified**, unattended and without touching `~/.zshrc`. Updates with oh-my-zsh's own `tools/upgrade.sh`, which pulls `master`. | Same |
| `zsh` | Distro package (dnf, apt, zypper or pacman), installed as root. | Homebrew |
| `zsh-default-shell` | Downloads nothing. Adds zsh to `/etc/shells` if needed, as root, then runs `chsh`. Takes effect at your next desktop login, not in a new terminal. | Same |
| `zsh-plugins` | Distro packages. Where there are none, or installing them fails, a `git clone` of each `zsh-users` repository's default branch over HTTPS, **unverified**. | Homebrew, then the same clone if that fails |
| `direnv` | Distro package. On other distros, or if the package install fails, direnv's own install script (`direnv.net/install.sh`), **unverified**. | Homebrew |
| `fzf` | Distro package. On other distros, or when the package is older than 0.48.0, the release tarball, **checked**. | Homebrew |
| `neovim` | The release tarball, **checked**. Skipped when a Neovim you installed some other way is already on `PATH`. | Same |
| `zoxide`, `fd`, `bat`, `ripgrep` | Distro package, upgraded in place when installed. Where the distro has none, or installing it fails, the upstream release tarball, **checked**, into `~/.local/bin`. | Homebrew |
| `btop`, `tmux`, `dig`, `lsof` | Distro package, upgraded in place when installed. No upstream-release fallback. | Homebrew. `dig` and `lsof` ship with macOS, so nothing is installed. |

### What a checked download proves

The digest comes from GitHub, next to the file. A match tells you the file you got is the file GitHub holds for that release: it was not corrupted or altered on the way. It does not tell you the project's release is trustworthy. If a release were published with bad content, its digest would match too.

### What runs as root

Only package-manager installs and two system edits:

- Installing a distro package (`dnf`, `apt-get`, `zypper` or `pacman`), through `sudo`, or `run0` where `sudo` is not available to you.
- `zsh-default-shell` adding zsh to `/etc/shells`.
- `neovim` removing a package-manager Neovim, and only if you answer yes. See [neovim](#neovim).

Vendor install scripts, release tarballs and `git clone` run as you and write into your home folder.

### The vendor install scripts

Four install scripts are run: oh-my-posh's, starship's, oh-my-zsh's and direnv's. Each is downloaded to a file first and run only if the download succeeded and the file is not empty. **Nothing checks what a script contains.** None of these projects publishes a signature or checksum for its script. If you would rather not run them, install those tools from your package manager or Homebrew instead.

### Copies you installed another way

The eight tools that use a distro package (`zoxide`, `fd`, `bat`, `ripgrep`, `btop`, `tmux`, `dig` and `lsof`) are never installed over a copy you installed some other way, by cargo, mise or your own Homebrew. The installer says where it found the copy and leaves it. A copy counts as workbench's only if it sits in the system's package folders (`/usr/bin`, `/bin`, `/usr/sbin`, `/sbin`, or Homebrew's `bin` on macOS) or, for the four with an upstream fallback, in `~/.local/bin`. Anything else, such as `/usr/local/bin`, is yours.

Neovim follows the same rule in its own way. See [neovim](#neovim).

### EPEL on RHEL, Rocky and Alma

workbench does not enable EPEL for these tools. On RHEL, Rocky and Alma, `zoxide`, `fd`, `bat`, `ripgrep` and `btop` come from it. If the package is not found, the installer says so. Enable EPEL first, or let `zoxide`, `fd`, `bat` or `ripgrep` fall back to the upstream release. On Fedora the installer does not mention EPEL.

One exception: `fzf` on a host that has `yum` but not `dnf` installs the `epel-release` package first.

## Each tool

### oh-my-posh

`wb tools install oh-my-posh` upgrades an existing install with `oh-my-posh upgrade`. On macOS it uses Homebrew, and falls back to oh-my-posh's own updater. [Prompt](prompt.md) covers themes.

### oh-my-zsh

The installer script is fetched from oh-my-zsh's `master` branch. It runs unattended with `~/.zshrc` kept, no login shell change and no new zsh at the end. `wb tools install oh-my-zsh` on an existing install runs oh-my-zsh's own upgrade script. That script pulls `master`. It needs zsh. [Prompt](prompt.md#oh-my-zsh-updates) says why oh-my-zsh does not update itself.

### zsh-plugins

Installs `zsh-autosuggestions` and `zsh-syntax-highlighting`. It needs zsh, and needs `git` for the clone fallback. [zsh](zsh.md#zsh-plugins) says where they are looked for.

### direnv

Installed as a package where it is available, and upgraded in place. When there is no package, or the package install fails, the installer runs direnv's own script into `~/.local/bin`, and warns if that folder is not on your `PATH`. Open a new shell afterwards so [direnv's hook](direnv.md) starts.

### fzf

fzf's shell integration needs 0.48.0 or newer. On Linux, the installer:

1. Refreshes `~/.local/bin/fzf` from the release if that is the fzf you are using. A distro package cannot update it.
2. Otherwise installs the distro package.
3. Uses the release tarball, **checked**, if there is no package, the package install fails, or the package is older than 0.48.0.
4. Warns if the first `fzf` on your `PATH` is still older than 0.48.0. `~/.local/bin` must come before the distro's folder.

On macOS, it uses Homebrew. [Navigation](navigation.md#fzf) covers what the integration does.

### neovim

Neovim always comes from the upstream release tarball, **checked**, on every platform including macOS. It is installed to `~/.local/opt/nvim-<version>` with `~/.local/bin/nvim` linking to it. This module ships no Neovim config.

If a Neovim from your package manager, mise, Homebrew or anywhere else is already the first `nvim` on `PATH`, the installer leaves it and stops. It installs and upgrades only its own copy. To switch, remove the other copy first.

Before it installs, it tidies up older workbench-style installs:

- **A stray `~/.local/bin/nvim` file** that is not a link (an old wrapper script) is moved to `~/.local/bin/nvim.pre-workbench.bak`, not deleted.
- **A stale `~/.local/share/nvim/nvim.appimage`** is deleted. Only that one file: the rest of `~/.local/share/nvim`, which holds your plugins and data, is never touched.
- **A package-manager Neovim.** The installer warns, and asks `Remove the package-manager Neovim too? [y/N]`. It removes it, as root, only if you answer yes. It does not ask when other packages depend on Neovim, and it does not ask in a shell with no terminal. `~/.local/bin` comes first on `PATH`, so the tarball wins either way.

After installing, it **deletes every other `~/.local/opt/nvim-*` folder**, so only the newest stays. Do not keep your own folders with that name there.

On macOS it clears the quarantine attribute from the install folder (`xattr -cr`). The tarball is not notarised, and without this Gatekeeper blocks it.

### zoxide, fd, bat, ripgrep

Distro package first. Package names: `fd-find` on RHEL-family and Debian, `fd` elsewhere. `ripgrep` provides the `rg` command. Without a package, or if installing it fails, the installer downloads the upstream release for your CPU (x86_64 or aarch64) and installs it to `~/.local/bin`. It needs `curl` and `tar` (or `unzip`).

For `fd`, a program called `fd` counts only if it is sharkdp's fd. On Debian and Ubuntu, `fd` can be `fdclone`, a different program. [Navigation](navigation.md#debian-and-ubuntu-names) explains the `fdfind` and `batcat` names.

`zoxide` prints a short note after installing, saying how to make `cd` use it.

### btop, tmux, dig, lsof

Distro package only. `dig` is `bind-utils` on RHEL and SUSE, `bind9-dnsutils` on Debian (`dnsutils` on older releases) and `bind` on Arch. `btop` has no package on Debian 11, and the installer says so. `tmux` mentions when this module's [tmux defaults](tmux-vim.md) are already in your config.

## macOS and Homebrew

Most macOS installers use Homebrew, and stop with a message if it is missing. Install Homebrew from [brew.sh](https://brew.sh). If you use [workbench-distro](https://github.com/GingerGraham/workbench-distro/blob/main/docs/homebrew.md), `wb tools install brew` does it for you.

## Files and undoing it

| What | Where |
|---|---|
| Distro packages | Your package manager. Remove them with it. |
| Release downloads | `~/.local/bin`. Delete the file. |
| Neovim | `~/.local/opt/nvim-<version>`, with the link `~/.local/bin/nvim`. |
| oh-my-zsh | `~/.oh-my-zsh`. |
| Cloned zsh plugins | `~/.local/share/zsh/plugins/`. |

Installers never run on a schedule, and `wb update` never runs them.

## Related

- [Prompt](prompt.md), [zsh](zsh.md), [direnv](direnv.md), [Navigation](navigation.md) and [tmux and vim](tmux-vim.md): what each tool does once installed.
- [Reference](reference.md#installers): the one-line list.
