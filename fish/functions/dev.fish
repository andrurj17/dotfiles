function dev --description 'Open a Ghostty tab or cmux workspace: Claude on the left, lazygit and a shell on the right'
    argparse --name=dev s/shell h/help -- $argv
    or return 1

    if set -q _flag_help
        echo 'dev            layout in your main folder ($DEV_HOME)'
        echo "dev .          layout in the current folder"
        echo "dev <path>     layout in that folder"
        echo "dev <name>     layout in a folder you have visited, as with z"
        echo "dev -s ...     same, but a plain shell instead of Claude"
        echo "In a folder of repos, the top right pane lets you pick one for lazygit."
        return 0
    end

    if not set -q CMUX_TUI_TERMINAL_ID; and not set -q CMUX_SURFACE_ID; and test "$TERM_PROGRAM" != ghostty
        echo "dev: run this inside Ghostty or cmux" >&2
        return 1
    end

    # Folder that plain "dev" opens. Set DEV_HOME in conf.d/local.fish.
    set -l dir $DEV_HOME
    test -n "$dir"; or set dir $PWD
    if set -q argv[1]
        if test -d "$argv[1]"
            set dir (path resolve -- $argv[1])
        else
            set dir (zoxide query -- $argv 2>/dev/null)
            or begin
                echo "dev: no folder matches '$argv'" >&2
                return 1
            end
        end
    else if not test -d "$dir"
        echo "dev: $dir doesn't exist. Change DEV_HOME in ~/.config/fish/conf.d/local.fish" >&2
        return 1
    end

    # An empty command means a plain shell
    set -l left ''
    set -l top ''
    if git -C $dir rev-parse --is-inside-work-tree &>/dev/null
        if not set -q _flag_shell; and type -q claude
            set left claude
        end
        type -q lazygit; and set top lazygit
    else if test "$dir" != "$HOME"; and test -n "$(fd --hidden --no-ignore --max-depth 3 --exclude node_modules --glob .git --max-results 1 $dir 2>/dev/null)"
        # A folder of repos: Claude sees them all, lgr picks one for lazygit
        if not set -q _flag_shell; and type -q claude
            set left claude
        end
        type -q lazygit; and set top lgr
    else
        echo "dev: no Git repos in $dir, so all panes are plain shells"
    end

    # cmux 2: make a workspace, split it, then type each pane's command into its shell.
    # Quitting a program leaves you in that shell.
    if set -q CMUX_TUI_TERMINAL_ID
        set -l cd "cd "(string escape -- $dir)"; and clear"
        set -l ids '"%s":"([^"]+)"'

        set -l made (cmux workspace create --name (path basename $dir) --json | string collect)
        set -l ws (string match -rg (printf $ids workspace_id) -- $made)
        set -l pane_1 (string match -rg (printf $ids pane_id) -- $made)
        set -l term_1 (string match -rg (printf $ids terminal_id) -- $made)

        set made (cmux pane $pane_1 split --right --json | string collect)
        set -l pane_2 (string match -rg (printf $ids pane_id) -- $made)
        set -l term_2 (string match -rg (printf $ids terminal_id) -- $made)

        set made (cmux pane $pane_2 split --down --json | string collect)
        set -l term_3 (string match -rg (printf $ids terminal_id) -- $made)

        if test -z "$term_1" -o -z "$term_2" -o -z "$term_3"
            echo "dev: cmux couldn't build the layout. Its commands may have changed." >&2
            return 1
        end

        set -l line_1 $cd
        set -l line_2 $cd
        test -n "$left"; and set line_1 "$cd; and $left"
        test -n "$top"; and set line_2 "$cd; and $top"
        cmux terminal $term_1 write --quiet --text $line_1\n
        cmux terminal $term_2 write --quiet --text $line_2\n
        cmux terminal $term_3 write --quiet --text $cd\n

        cmux workspace $ws focus --quiet
        cmux pane $pane_1 focus --quiet
        return
    end

    # Older cmux: build the layout in one go
    if set -q CMUX_SURFACE_ID
        set -l pane '{"pane":{"surfaces":[{"type":"terminal","command":"%s"}]}}'
        set -l plain '{"pane":{"surfaces":[{"type":"terminal"}]}}'
        set -l l $plain
        set -l t $plain
        test -n "$left"; and set l (printf $pane $left)
        test -n "$top"; and set t (printf $pane $top)
        cmux workspace create --name (path basename $dir) --cwd $dir --focus true \
            --layout "{\"direction\":\"horizontal\",\"split\":0.5,\"children\":[$l,{\"direction\":\"vertical\",\"split\":0.5,\"children\":[$t,$plain]}]}" >/dev/null
        return
    end

    # Ghostty: each program runs inside a shell, so quitting it leaves that shell open
    set -l shell (status fish-path)" --login --interactive --init-command"
    test -n "$left"; and set left "$shell $left"
    test -n "$top"; and set top "$shell $top"
    osascript -e '
on run argv
    set theDir to item 1 of argv
    set leftCommand to item 2 of argv
    set topCommand to item 3 of argv
    tell application "Ghostty"
        set cfg to new surface configuration
        set initial working directory of cfg to theDir
        set leftCfg to new surface configuration
        set initial working directory of leftCfg to theDir
        if leftCommand is not "" then set command of leftCfg to leftCommand
        set topCfg to new surface configuration
        set initial working directory of topCfg to theDir
        if topCommand is not "" then set command of topCfg to topCommand

        set newTab to new tab in front window with configuration leftCfg
        set mainPane to focused terminal of newTab
        set topPane to split mainPane direction right with configuration topCfg
        split topPane direction down with configuration cfg
        focus mainPane
    end tell
end run' $dir $left $top >/dev/null
end
