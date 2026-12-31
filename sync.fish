#!/usr/bin/env fish
# Copy this Mac's current settings into the repo. Then review with "git diff" and commit.

set -l repo (path dirname (path resolve (status filename)))
set -l config ~/.config

set -l files \
    fish/config.fish fish/fish_plugins fish/lazygit.yml fish/starship.toml \
    fish/functions/{dev,lgr,y,__source_cached,__repo_languages,fish_ssh_agent}.fish \
    fish/conf.d/{abbr,abbr-gh,config_sdk,rustup,fish_frozen_key_bindings,fish_frozen_theme}.fish \
    ghostty/config \
    cmux-next/cmux-next.json cmux-next/keybindings.json \
    alacritty/alacritty.toml \
    nvim/{init.lua,lazyvim.json,lazy-lock.json,stylua.toml,.gitignore}

# Every Lua file in the Neovim setup, so new plugin files are picked up too
for f in $config/nvim/lua/**.lua
    set -a files (string replace -- $config/ "" $f)
end

for f in $files
    if test -f $config/$f
        command mkdir -p (path dirname $repo/$f)
        command cp $config/$f $repo/$f
    else
        echo "skipped, not on this Mac: $f"
    end
end

git -C $repo status --short
