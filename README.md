# dotfiles

My terminal setup for macOS: Ghostty, cmux, fish and Starship, in Catppuccin Mocha.

| Folder | For |
|---|---|
| `fish/` | Shell, prompt (Starship), lazygit, and my own commands |
| `ghostty/` | Terminal |
| `cmux-next/` | cmux 2 |
| `nvim/` | Neovim (LazyVim) |
| `alacritty/` | Older terminal setup |
| `.gitconfig`, `ssh/` | Templates to fill in |

## My commands

| Command | What it does |
|---|---|
| `dev [folder]` | Opens Claude, lazygit and a shell side by side, in Ghostty or cmux |
| `lgr` | Lists the Git repos in a folder and opens one in lazygit |
| `y` | Opens yazi and stays in the folder you end up in |

To choose the folder that plain `dev` opens, create `~/.config/fish/conf.d/local.fish`:

```fish
set -gx DEV_HOME ~/path/to/projects
```

That file is for settings that belong to one Mac, so it stays out of this repo.

## Neovim

[LazyVim](https://www.lazyvim.org) with a few additions, in `nvim/lua/plugins/`:

| File | Adds |
|---|---|
| `claude.lua` | Claude Code connection, reviews with comments, and watching Claude work |
| `java.lua` | Runs the Java tool on Java 25, while each project keeps its own version |
| `looks.lua` | Error bubbles, a scrollbar with change marks, images and diagrams |
| `tabs.lua` | Space 1 to 9 to jump between file tabs |
| `theme.lua` | Catppuccin Mocha, see-through |

| Keys | What it does |
|---|---|
| `Space r p` | Pick a repo or worktree to review, those with changes first |
| `Space r r` | Review the changes here. `i` comments on a line, `C` copies the comments for Claude |
| `Space a w` | Follow changes as Claude makes them |
| `Space a l` | List Claude sessions: working, waiting or idle |
| `Space b p`, `Space 1` to `9` | Pin a file tab, jump to a tab |

My own code is in `nvim/lua/config/`: `watch.lua` lights up and follows changes made on disk and shows
Claude's status, and `repos.lua` lists the repos in `$DEV_HOME` that have changes.

Languages and other add-ons are listed in `nvim/lazyvim.json`. Change them with `:LazyExtras`.

## Set up a new Mac

```sh
brew bundle
mkdir -p ~/.config
cp -R fish ghostty cmux-next nvim ~/.config/
```

Then install [Fisher](https://github.com/jorgebucaran/fisher) in fish and run `fisher update`,
which installs the plugins listed in `fish/fish_plugins`.

Before you use Alacritty, change the theme path in `alacritty/alacritty.toml`.

## Save changes

```sh
fish sync.fish
git diff
```

Then commit and push.
