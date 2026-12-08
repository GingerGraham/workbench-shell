# Navigation

This page covers jumping between folders with zoxide, searching with fzf, and the fd and bat tools that fzf uses.

## The problem

Typing `cd ~/Projects/Acme/GitHub/billing-api` fifty times a week is slow. Finding a command you ran last month, or a file somewhere under the current folder, is slower. Three small tools fix this: zoxide remembers where you have been, fzf searches a list as you type, and fd and bat make fzf's file search fast and its previews readable.

Each one switches on only when it is installed. Install what you want:

```sh
wb tools install zoxide fzf fd bat
```

## zoxide

zoxide keeps a ranked list of folders you visit, and jumps to the best match for a few letters.

```sh
z proj          # jump to the folder that best matches "proj"
z acme api      # every word has to match
zi              # pick from the list with fzf
```

zoxide learns from every folder you enter, however you got there. It has nothing to show until you have moved around for a while.

### Using zoxide through `cd`

To make `cd` itself do this, add one line to your overrides file (`wb settings edit shell`):

```sh
export ZOXIDE_CMD="cd"
```

Open a new shell. `cd` then jumps by partial name, and behaves exactly like `cd` for a path that exists. `cdi` is the picker, in place of `zi`.

`ZOXIDE_CMD` must start with a lowercase letter and contain only lowercase letters, digits, `_` and `-`. Anything else is reported, and `z` is used.

### When a name is already taken

An alias or function you already have is left alone. If you have your own `z`, `zi`, `cd` or `cdi`, zoxide still learns your folders but does not define those names, and the first interactive shell says which name it skipped. The message appears once. It is remembered in `~/.local/share/workbench/zoxide-clash.seen`.

If your own startup file already runs `zoxide init`, workbench does not run it a second time.

## fzf

fzf is a fuzzy finder. It reads a list, lets you type to narrow it, and returns your choice. With workbench's integration, a new shell gets:

| Keys | What it does |
|---|---|
| Ctrl-R | Search your command history. |
| Ctrl-T | Pick files, and put the choice on the command line. |
| Alt-C | Pick a folder, and `cd` into it. |
| Tab after `**` | Fuzzy completion, for example `vim **<Tab>`. |

The integration needs **fzf 0.48.0 or newer**. With an older fzf, new shells say so, and the keys are not bound. `wb tools upgrade fzf` installs a current one. [Tools](tools.md#fzf) says where it comes from.

### The defaults and what they change

workbench sets these only when you have not set them, so an existing fzf setup keeps its own values:

| Variable | Default | What it changes |
|---|---|---|
| `FZF_DEFAULT_OPTS` | `--height 40% --layout=reverse --border` | A list that takes 40% of the screen, with the prompt on top and a border. |
| `FZF_DEFAULT_COMMAND` | `fd --type f --hidden --follow --exclude .git` | Where file lists come from. Only set when fd is installed. |
| `FZF_CTRL_T_COMMAND` | the same as `FZF_DEFAULT_COMMAND` | The Ctrl-T list. |
| `FZF_ALT_C_COMMAND` | `fd --type d --hidden --follow --exclude .git` | The Alt-C list. |
| `FZF_CTRL_T_OPTS` | A `bat` preview of the first 500 lines | A preview pane in Ctrl-T. Only set when bat is installed. |

With fd, the lists are fast and skip files your `.gitignore` excludes. They include hidden files and follow symlinks, and leave out `.git`. Without fd, fzf uses its own search and these four rows are not set.

To use different settings, set the variable yourself, in your overrides file or `settings.sh`.

## fd and bat

[fd](https://github.com/sharkdp/fd) finds files. [bat](https://github.com/sharkdp/bat) prints files with syntax highlighting. Install them with `wb tools install fd bat`.

### Debian and Ubuntu names

On Debian and Ubuntu, the packages install the commands as `fdfind` and `batcat`. The name `fd` there belongs to a different package, `fdclone`, a file manager.

workbench handles it in two places:

- **Aliases.** `fd` is aliased to `fdfind`, and `bat` to `batcat`, for your interactive use. The `fd` alias is skipped when a real `fd` command exists, so it never hides `fdclone` or your own copy.
- **fzf.** fzf runs its commands without your aliases, so its defaults call `fdfind` and `batcat` by name.

Elsewhere, the commands are `fd` and `bat`.

### cat

With bat installed, `cat` is an alias for `bat -p` (`batcat -p` on Debian), which prints with syntax colours and no decoration. Use `command cat` for the real one. [Aliases](aliases.md) says how an alias of yours takes priority.

## Related

- [Tools](tools.md): installing zoxide, fzf, fd and bat, and how each download is checked.
- [Aliases](aliases.md): `cat`, `fd` and `bat`.
- [Editors](editors.md): `BAT_THEME`.
- [Reference](reference.md): every setting on this page.
