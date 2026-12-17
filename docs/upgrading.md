# Upgrading

This page covers what changes when you move from workbench-shell 0.7.x, and from 0.8.5 or earlier tmux plugin setups, to the current release. If you installed recently, you need none of it.

## From 0.7.x: tmux and vim become blocks

0.7.x copied whole `tmux.conf` and `vimrc` files into your home folder. Now workbench adds one marked block at the top of your own file instead. [tmux and vim](tmux-vim.md) explains the block.

On the first update to the new release, workbench converts each file:

- **A copy you never edited** becomes a file holding only the block.
- **A copy you edited** keeps everything you have, with the block added at the top. Those lines include 0.7.x's defaults, and because your lines win, they keep overriding future changes to this module's defaults. `wb files status` and a one-line warning say so.

To follow the module's defaults again, delete the old default lines from your file and keep only your own changes. To see which lines are yours, compare your file with the module's:

```sh
diff ~/.vimrc ~/.local/share/workbench/modules/shell/current/files/vimrc
diff ~/.tmux.conf ~/.local/share/workbench/modules/shell/current/files/tmux.conf
```

Use `~/.config/tmux/tmux.conf` in the second command if that is where your tmux config is.

## Defaults added without asking

On a host where workbench created your tmux config or vimrc only to hold its block, the first update after workbench-core 2.40 asks once, for each file, whether to keep workbench's defaults (`use`) or go back to the tools' own (`keep`, which removes the block, and the file too if nothing else is in it). `wb files resolve shell all use --yes` answers `use` for both. Files you already had are not asked about.

## If you used the tmux plugins

The tmux plugins became optional in 0.8.6. The block used to declare the plugins and run TPM from the top of your file. It now holds only plain settings. **Your tmux loses the theme and plugins until you add this as the last line of your own tmux config:**

```
source-file -q ~/.local/share/workbench/modules/shell/current/files/tmux-plugins.conf
```

Workbench removes nothing. TPM and the plugins stay in `~/.tmux/plugins`. It does not touch a boot-time autostart that tmux-continuum installed earlier. The plugin defaults now have `@continuum-boot` set to `off`, so a fresh setup does not install one. [tmux and vim](tmux-vim.md#tmux-plugins-optional) has the details.

## `open-workspace` has moved

`open-workspace` now belongs to workbench-devtools, and was removed from this module in 1.0.0. Run `wb add devtools` to keep it. It finds workspaces by Context and Provider under `~/Projects`, and no longer takes a folder argument. [Workspaces](https://github.com/GingerGraham/workbench-devtools/blob/main/docs/workspaces.md) there explains it.

To keep using an old folder, set `WORKBENCH_WORKSPACES_EXTRA_DIRS="~/Development/workspaces"` in `~/.config/workbench/local/settings.sh`.

## Your overrides file may be older than the docs

The overrides file (`~/.config/workbench/local/overrides/shell.sh`) is written once and never updated. If you have had it for a while, it may not contain the `ZOXIDE_CMD` example or others added since. Nothing is wrong: every setting there has a default. Add a line when you want one. [Reference](reference.md#settings) lists them all.

## Related

- [tmux and vim](tmux-vim.md)
- [Reference](reference.md)
