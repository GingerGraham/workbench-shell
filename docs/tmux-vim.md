# tmux and vim

This page covers the tmux and vim defaults, how they sit alongside your own config, and the optional tmux plugins.

## The problem

You want the same sane tmux and vim settings on every machine: mouse support, windows numbered from 1, line numbers, four-space indents. But you also have your own tmux config and vimrc, and a module that replaces them would undo your work.

## How it works

`wb add shell` adds one marked **block** at the top of your own tmux config and your own vimrc. The block loads this module's `tmux.conf` and `vimrc` straight from the module, so updates take effect with nothing copied:

```
# >>> workbench shell/tmux.conf under >>>
# Managed by workbench (wb files status). Put your settings outside this block.
source-file -q ".../modules/shell/current/files/tmux.conf"
# <<< workbench shell/tmux.conf under <<<
set -g mouse off        # yours: wins, because tmux keeps the last value
```

Both tools use the last value they read, so what you write below the block wins.

- **Which file.** The one the tool already reads. For tmux: `~/.tmux.conf`, then `~/.config/tmux/tmux.conf`. For vim: `~/.vimrc`, then `~/.vim/vimrc`, then `~/.config/vim/vimrc`. If you have none, workbench asks before adding its defaults and shows what they change. Say yes and it creates `~/.config/tmux/tmux.conf` (`~/.tmux.conf` before tmux 3.1) and `~/.vimrc`. Say no and tmux and vim keep their own defaults. With no terminal to ask in, it waits, and a new shell reminds you. It never creates a second file beside yours.
- **Your settings win.** Everything outside the block is yours and is never changed. Put your settings below it.
- **The defaults are not editable.** The files the block loads are replaced on every update. Change a setting by overriding it below the block.

`wb files status shell` lists both blocks under "Layers".

## What the defaults set

<!-- workbench:preferences:start -->
<!-- Generated from the summary: lines in workbench.yml. Edit them there, then run workbench-core's .github/scripts/module-ci/check-preference-docs.sh --write. -->

**tmux** (`tmux.conf`)

- mouse on
- 10000 lines of scrollback
- windows and panes numbered from 1; windows renumber when one closes
- 256-colour terminal, with true-colour passthrough

**vim** (`vimrc`)

- line numbers, absolute and relative
- 4-space indents with spaces, and auto-indent
- lines wrap at 100 characters as you type
- mouse on
- the industry colour scheme
- incremental smart-case search, with matches highlighted
- folding by indent
- autowrite on; reads a .vimrc from the folder you start vim in

<!-- workbench:preferences:end -->

The shell is not set. tmux uses your login shell. The block also holds default values for the plugin options in the next section. They do nothing unless you add the plugins.

For the full editor experience, use Neovim: `wb tools install neovim`. This module installs it but ships no Neovim config.

## Commands

Three shortcuts exist when tmux is installed:

```sh
tmux-new        # tmux new-session -s main
tmux-attach     # tmux attach-session -t main
tmux-reload     # reload your tmux config
```

`tmux-reload` reloads the first of `~/.tmux.conf`, `$XDG_CONFIG_HOME/tmux/tmux.conf` and `~/.config/tmux/tmux.conf` that exists, which includes the block. With none of them, it says so and returns 1. An alias or function called `tmux-reload` that you defined yourself is left alone.

Install tmux with `wb tools install tmux`. [Tools](tools.md) covers it.

## tmux plugins (optional)

The block declares no plugins and starts nothing. The plugins are a separate step you opt into. They are tmux-sensible, tmux-window-name, Dracula (the theme), tmux-resurrect, tmux-continuum, tmux-sidebar and better-mouse-mode, loaded with TPM, the tmux plugin manager.

Add this as the **last line** of your own tmux config:

```
source-file -q ~/.local/share/workbench/modules/shell/current/files/tmux-plugins.conf
```

If `XDG_DATA_HOME` is set, the path starts there. The line has to be last because TPM reads the plugin list, and the plugin options set before it, when it runs. Put your own `set -g @plugin '...'` lines and any plugin options you want to change above that line.

The theme uses its own widgets, including one for the weather. Dracula's documentation says what each one does. The sidebar needs the `tree` command.

### What gets downloaded

On the first tmux start without `~/.tmux/plugins/tpm`, tmux runs `git clone https://github.com/tmux-plugins/tpm` and installs each plugin from its default branch. **None of this is verified.** Nothing checks the contents against a signature, a checksum or a tag. That is why the plugins are optional, and why they are not on by default. This step needs `git` and network access.

### Starting tmux at boot

`@continuum-boot` is `off`. tmux-continuum therefore does not install a boot-time autostart. To turn it on, set `set -g @continuum-boot 'on'` in your own tmux config, above the `source-file` line.

## Files and undoing it

| What | Where | Yours to edit? |
|---|---|---|
| The block | top of your tmux config and your vimrc | Edit outside it. Workbench rewrites inside it. |
| `tmux.conf`, `vimrc`, `tmux-plugins.conf` | In the module, under `~/.local/share/workbench/modules/shell/current/files/` | No. Replaced on every update. |
| TPM and its plugins | `~/.tmux/plugins` | Yours. Workbench never removes them. |

To remove or change the blocks:

```sh
wb files policy shell tmux.conf skip    # remove the tmux block, and never add it again
wb files policy shell vimrc skip        # the same for vim
wb files resolve shell vimrc use        # where you have no config: add the defaults
wb files resolve shell vimrc keep       # ...or keep vim's own (the same for tmux.conf)
wb add shell --skip-layer tmux.conf     # never add it in the first place
wb files use shell tmux.conf            # back up your file, and leave only the block
wb files restore shell tmux.conf        # put your file back
```

You can also delete the two marker lines yourself, and workbench will not add the block again. [Your config files](https://github.com/GingerGraham/workbench-core/blob/main/docs/guide/config-files.md) in the core guide explains blocks in more detail.

To stop using the plugins, remove the `source-file` line. TPM and the plugins stay in `~/.tmux/plugins` until you delete that folder.

## Related

- [Upgrading](upgrading.md): moving from 0.7.x, which copied whole files, and from the plugins before they became optional.
- [Tools](tools.md): installing tmux and Neovim.
- [Reference](reference.md): the aliases and files.
