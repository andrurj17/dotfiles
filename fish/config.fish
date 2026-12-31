# Homebrew. Same as "brew shellenv", written out because running it takes 40 ms.
set -gx HOMEBREW_PREFIX /opt/homebrew
set -gx HOMEBREW_CELLAR /opt/homebrew/Cellar
set -gx HOMEBREW_REPOSITORY /opt/homebrew
fish_add_path --global --move --path /opt/homebrew/bin /opt/homebrew/sbin
test -n "$MANPATH"; and set -gx MANPATH (string replace --regex '^:*(.*?):*$' ':$1' -- "$MANPATH")
set -q INFOPATH; or set INFOPATH ''
set -gx INFOPATH /opt/homebrew/share/info $INFOPATH

fish_add_path --global --move --path ~/.local/bin

# pnpm
set -gx PNPM_HOME "$HOME/Library/pnpm"
if not string match -q -- "$PNPM_HOME/bin" $PATH
  set -gx PATH "$PNPM_HOME/bin" $PATH
end
# pnpm end

# Keep SDKMAN's Java and Grails ahead of /usr/bin. macOS moves them to the end
# when a shell starts inside another one. Versions picked with "sdk use" are kept.
if set -q SDKMAN_CANDIDATES_DIR
    set -l sdk_paths (string match -- "$SDKMAN_CANDIDATES_DIR/*" $PATH)
    and set -gx PATH $sdk_paths (string match --invert -- "$SDKMAN_CANDIDATES_DIR/*" $PATH)
end

if status is-interactive
    # Warp only: tells Warp that this shell has loaded
    if test "$TERM_PROGRAM" = WarpTerminal
        printf '\eP$f{"hook": "SourcedRcFileForWarp", "value": { "shell": "fish"}}\x9c'
    end

    # Colours shared by bat and delta
    set -gx BAT_THEME "Catppuccin Mocha"

    # Prompt. Config: ~/.config/fish/starship.toml
    if type -q starship
        set -gx STARSHIP_CONFIG $__fish_config_dir/starship.toml
        # Language label. Runs now, then whenever the folder or version changes.
        __repo_languages
        __source_cached starship init fish --print-full-init
        # Shrink earlier prompts to a single arrow
        enable_transience
    end

    # z <name> jumps to a folder, zi picks from a list
    type -q zoxide; and __source_cached zoxide init fish

    # Ctrl+T finds files, Alt+C (left Option) finds folders
    if type -q fzf
        set -gx FZF_DEFAULT_OPTS "--height=60% --layout=reverse --border=rounded --color=bg+:#313244,spinner:#f5e0dc,hl:#f38ba8,fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc,marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8,border:#6c7086"
        if type -q fd
            set -gx FZF_DEFAULT_COMMAND "fd --type f --hidden --exclude .git"
            set -gx FZF_CTRL_T_COMMAND $FZF_DEFAULT_COMMAND
            set -gx FZF_ALT_C_COMMAND "fd --type d --hidden --exclude .git"
        end
        type -q bat; and set -gx FZF_CTRL_T_OPTS "--preview 'bat --color=always --style=numbers --line-range=:200 {}'"
        type -q eza; and set -gx FZF_ALT_C_OPTS "--preview 'eza --tree --level=2 --icons --color=always {}'"
        __source_cached fzf --fish
    end

    # Ctrl+R searches history. Loaded after fzf so that it wins Ctrl+R.
    # Sync and update checks are off.
    if type -q atuin
        set -gx ATUIN_AUTO_SYNC false
        set -gx ATUIN_UPDATE_CHECK false
        set -gx ATUIN_BIND_UP_ARROW false
        set -gx ATUIN_ENTER_ACCEPT false
        __source_cached atuin init fish
    end

    # Neovim opens when another tool needs an editor: git, lazygit (e) and Claude Code (Ctrl+G)
    type -q nvim; and set -gx EDITOR nvim; and set -gx VISUAL nvim

    # Readable git diffs. n and N jump between files.
    type -q delta; and set -gx GIT_PAGER "delta --navigate --line-numbers"

    # lazygit settings: ~/.config/fish/lazygit.yml, plus your own file if you make one
    set -gx LG_CONFIG_FILE $__fish_config_dir/lazygit.yml
    set -l lg_own "$HOME/Library/Application Support/lazygit/config.yml"
    test -f "$lg_own"; and set -gx LG_CONFIG_FILE "$lg_own,$LG_CONFIG_FILE"

    # Short names that expand as you type
    abbr lg lazygit
    abbr cat "bat --paging=never"
    abbr ll "eza -la --icons --git --group-directories-first"
    abbr lt "eza --tree --level=2 --icons --git-ignore"
end
