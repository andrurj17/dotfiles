# dotfiles

My terminal setup for macOS: Ghostty, cmux, fish and Starship, in Catppuccin Mocha.

| Folder | For |
|---|---|
| `fish/` | Shell, prompt (Starship), lazygit, and my own commands |
| `ghostty/` | Terminal |
| `cmux-next/` | cmux 2 |
| `nvim/` | Neovim (LazyVim) |
| `alacritty/`, `lvim/` | Older setups |
| `.gitconfig`, `ssh/` | Templates to fill in |

## My commands

| Command | What it does |
|---|---|
| `dev [folder]` | Opens Claude, lazygit and a shell side by side, in Ghostty or cmux |
| `lgr` | Lists the Git repos in a folder and opens one in lazygit |
| `y` | Opens yazi and stays in the folder you end up in |

To choose the folder that plain `dev` opens, create `~/.config/fish/conf.d/local.fish`:

```fish
set -g DEV_HOME ~/path/to/projects
```

That file is for settings that belong to one Mac, so it stays out of this repo.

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
