# Prompt

This page covers choosing a prompt engine, forcing one, switching themes, and keeping a prompt you manage yourself.

## The problem

A shell prompt is drawn by a program or a framework, not by the shell. Three popular ones are oh-my-posh, starship and oh-my-zsh, and each wants to be started from your shell's startup file. If two of them start, you get two prompts fighting each other. If you move between machines, you want the same prompt without remembering which one is installed where.

workbench-shell starts exactly one. You install the engine you like, and workbench finds it.

## How it works

A **prompt engine** is the program or framework that draws your prompt. workbench-shell knows three:

| Engine | Installed when | Starts in |
|---|---|---|
| oh-my-posh (`omp`) | `oh-my-posh` is on your `PATH` | bash and zsh |
| starship (`starship`) | `starship` is on your `PATH` | bash and zsh |
| oh-my-zsh (`omz`) | `~/.oh-my-zsh` exists | zsh only |

If more than one is installed, the first row wins: oh-my-posh, then starship, then oh-my-zsh. The others stay quiet. Install a higher engine and the prompt changes at your next shell. Remove it and the next one takes over.

Whichever engine wins is named in `WORKBENCH_PROMPT_ENGINE`:

```sh
echo "$WORKBENCH_PROMPT_ENGINE"      # omp, starship or omz
```

If no engine wins, workbench uses a plain fallback prompt and the variable reads `fallback`. That prompt is only set in bash. In zsh, your own `PROMPT` is left as it is.

Two cases change this:

- If starship is already hooked in by your own startup file (`starship init` in your `.bashrc`, say), workbench does not initialise it a second time. It still counts starship as the engine. oh-my-posh and oh-my-zsh have no such check: if one of them wins, workbench starts it even when your own file already did. Remove it from your own file, or choose another engine or `none`.
- In a plain shell (`WORKBENCH_PLAIN_SHELL=true`, which workbench's `plain-shell` command sets; `pretty-shell` undoes it), no engine starts.

## Choosing an engine

`set-prompt-engine` makes the choice and keeps it across restarts and updates:

```sh
set-prompt-engine starship   # force one engine: omp, starship or omz
set-prompt-engine none       # start no engine
set-prompt-engine auto       # remove the preference; back to the election
wb reload                    # or open a new shell, to see the change
```

It takes exactly one argument. Anything else prints the usage and stops.

| Value | What happens |
|---|---|
| `omp`, `starship`, `omz` | That engine is used, whatever else is installed. |
| `none` | No engine starts. See [A prompt you manage yourself](#a-prompt-you-manage-yourself). |
| `auto` | The saved choice is removed. The election above decides. |

`set-prompt-engine` warns when you name an engine that is not installed. The prompt then has no engine until you install it. It does not fall back to the election, because you asked for that engine.

The choice is saved as one line in your overrides file, `~/.config/workbench/local/overrides/shell.sh`:

```sh
export WORKBENCH_OVERRIDE_PROMPT_ENGINE="starship"
```

You can write that line yourself instead. Valid values are `omp`, `starship` and `omz`. Any other value, such as `none`, starts no engine. `wb settings edit shell` opens the file. The overrides file is yours, and updates never touch it.

## Themes

### oh-my-posh

oh-my-posh reads a theme file. The default is `atomic`. workbench looks for the theme folder in `~/.cache/oh-my-posh/themes`, then Homebrew's `oh-my-posh/themes` folder, then `~/themes`. If the folder or the theme is missing, oh-my-posh starts with its own built-in default.

These three commands exist only while oh-my-posh is the engine in use:

```sh
omp-themes                             # list every theme, drawn as a preview
set-omp-theme jandedobbeleer           # try a theme in this shell only
set-omp-theme-permanent jandedobbeleer # use it now, and in every new shell
```

`set-omp-theme` and `set-omp-theme-permanent` take one theme name and stop with a message if the theme is not in the folder. `omp-themes` lists what is there. `set-omp-theme-permanent` writes `export OMP_THEME="jandedobbeleer"` into your overrides file, replacing an earlier line of that name. You can write the line yourself too.

Themes are listed at [ohmyposh.dev/docs/themes](https://ohmyposh.dev/docs/themes).

### starship

starship reads `~/.config/starship.toml`, or the file `STARSHIP_CONFIG` names. workbench ships a starter file that shows the directory, git branch and status, AWS and Azure context, Terraform workspace, Go and Python, and how long the last command took. It is a whole-file copy: while you leave it alone it follows the module, and once you edit it workbench never changes it again. [Files](reference.md#files) explains this, and `edit-starship-config` opens it. [Editors](editors.md#edit-starship-config-and-edit-direnv-config) covers that command.

### oh-my-zsh

oh-my-zsh reads `ZSH_THEME`. The default is `jonathan`. Set it in your overrides file:

```sh
export ZSH_THEME="robbyrussell"
```

workbench also loads these oh-my-zsh plugins: `aliases`, `git`, `kubectl` and `terraform`. To use your own list, set `plugins` in the overrides file before anything else reads it:

```sh
plugins=(git docker)
```

A `plugins` list you set replaces the default. It is not added to it. Each plugin adds startup time, so keep the list short.

Other oh-my-zsh settings this module makes: shell history with date stamps in `yyyy-mm-dd` form, command correction on (zsh offers a fix when you mistype a command), and dots shown while completion waits.

## oh-my-zsh updates

oh-my-zsh is set to reminder mode. Every 7 days it shows a notice and nothing more. It does not pull its own `master` branch behind your back, because that code runs in every zsh you start. Update when you choose to:

```sh
omz update
wb tools upgrade oh-my-zsh     # the same, through oh-my-zsh's own upgrade script
```

`wb tools install oh-my-zsh` runs oh-my-zsh's installer unattended and leaves your `~/.zshrc` alone. workbench's loader lives there, and this module loads oh-my-zsh itself. The installer does not change your login shell (`wb tools install zsh-default-shell` does that) and does not start a new zsh when it finishes. [Tools](tools.md#oh-my-zsh) says how the installer script is fetched, and what is not checked.

## A prompt you manage yourself

If you set up your own prompt, tell workbench so it does not start another:

```sh
set-prompt-engine none
```

workbench removes none of your own prompt hooks. When one is already registered, workbench's fallback prompt is not set either.

There is one catch in bash. With no engine, workbench still sets its simple fallback `PS1`, unless a `PROMPT_COMMAND` already exists when workbench loads. A plain `PS1` you set in your `.bashrc`, with no prompt manager behind it, can be replaced.

To keep a plain `PS1`, set it in `~/.config/workbench/local/settings.sh`. That file is read again after the fallback prompt, so it wins:

```sh
PS1='\u@\h:\w\$ '
```

zsh is not affected. workbench leaves `PROMPT` alone when no engine is chosen.

## Files and undoing it

| What | Where | Yours to edit? |
|---|---|---|
| Your engine choice and theme | `~/.config/workbench/local/overrides/shell.sh` | Yes. Never overwritten. |
| `starship.toml` | `~/.config/starship.toml` | Yes. Never changed once you edit it. |
| oh-my-zsh | `~/.oh-my-zsh` | Updated only when you ask. |

To undo a choice, run `set-prompt-engine auto`, and delete an `OMP_THEME` or `ZSH_THEME` line to go back to that engine's default. The engines themselves stay installed. Remove one with its own tool or your package manager.

## Related

- [Tools](tools.md): installing oh-my-posh, starship and oh-my-zsh.
- [Editors](editors.md): `edit-starship-config`.
- [zsh](zsh.md): oh-my-zsh needs zsh.
- [Reference](reference.md): every setting on this page.
