# Aliases

This page covers the aliases and small functions workbench-shell defines, how they give way to yours, and why one might be missing. [Reference](reference.md) lists every one.

## The problem

Short names save typing. But a module that defines `ls` or `cat` can break scripts and muscle memory, and one that overwrites an alias you set up yourself is worse. And an alias for a tool you do not have, such as `battery` without `acpi`, only gives you an error.

## How it works

workbench never replaces an alias or function it did not define itself. When a name is already taken by one of yours, or by your distribution's profile, workbench leaves it alone. The loader mentions this once, and `wb status` lists every name that was left alone.

The rules:

- **Yours win.** If your startup file defines the alias, or you define it at the prompt, your version is kept. This holds on `wb reload` too.
- **A later definition wins.** An alias of yours defined after workbench loads replaces workbench's. Workbench's own aliases are refreshed on each reload, so a module update takes effect.
- **A tool must exist.** An alias for a tool is defined only when that tool is installed. `cat` becoming `bat` needs bat. `wb functions` lists the aliases that are waiting for a tool separately, with what each needs and the `wb tools install` command that provides it.

Some names depend on the shell or the system rather than a tool, for example `zshreload` exists only in zsh, and `routeprint` uses `ip route` on Linux and `netstat -rn` on macOS. [Reference](reference.md#aliases) gives the condition for each.

[Core's existing setups guide](https://github.com/GingerGraham/workbench-core/blob/main/docs/guide/existing-setups.md#alias-and-function-clashes) explains clashes in more detail.

## Seeing what you have

```sh
aliases          # the full listing, aliases included (the same as wb functions)
reset-shell      # clear the screen and show the short summary a new shell shows
rs               # the same, shorter
installers       # wb tools list: every installer you can run
```

`aliases`, `reset-shell` and `rs` use `get-functions`, a command workbench provides. `installers` is shorthand for `wb tools list`.

## Commands that are not aliases

Two small functions live in the same file.

### get-public-ip

```sh
get-public-ip
```

Prints your public IPv4 and IPv6 addresses. It asks Google's name servers when `dig` is installed (a `TXT` lookup for `o-o.myaddr.l.google.com`), and otherwise uses `curl` against `icanhazip.com`. Either way, it contacts an outside service. A lookup that fails leaves its line empty, so the IPv6 line is empty when you have no IPv6. With `curl`, the error is printed above it. The command still ends with exit status 0.

### get-python-versions

```sh
get-python-versions
```

Lists the Python 3 programs in `/usr/bin` and `/usr/local/bin` with their versions. It lists regular files named `python3*`, so a link such as `python3` is skipped, and a version that sits in both folders appears twice. It does not look at a virtualenv, a version manager or anything else on your `PATH`.

## Things to know

- **`sshclear` removes every key from your running ssh-agent** (`ssh-add -D`). The keys stay on disk, but you will be asked for passphrases again when you next use them. With a password-manager agent, the effect depends on that agent.
- **`cat` and `bat`.** With bat installed, `cat` is `bat -p`. Use `command cat` for the real one. See [Navigation](navigation.md#cat).
- **`ls`.** workbench does not define `ls`. `lsa` and `lsr` call the real `ls` directly, so an `ls` alias of yours (eza, say) does not change them.
- **`code`** is an alias for `code-insiders`, and exists only when Insiders is installed without stable VS Code. With stable installed, `code` is stable VS Code.
- **`sshhosts`** runs `list-ssh-hosts` when [workbench-ssh](https://github.com/GingerGraham/workbench-ssh/blob/main/docs/reference.md#list-ssh-hosts) is installed. Without it, it prints the `Host` lines of `~/.ssh/config`, which does not include hosts from `config.d`.

## Related

- [Reference](reference.md): every alias, with the condition for each.
- [Navigation](navigation.md): `z`, fzf, `cat`, `fd` and `bat`.
- [zsh](zsh.md) and [Bash and zsh defaults](interactive.md): the shell-specific aliases.
