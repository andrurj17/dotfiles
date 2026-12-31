function lgr --description 'Pick a Git repo inside this folder and open it in lazygit'
    # Looks up to two folders deep. .git can be a folder or, in worktrees, a file.
    set -l repos (fd --hidden --no-ignore --max-depth 3 --exclude node_modules --glob .git . --exec echo '{//}' | string replace -r '^\./' '' | sort)
    if test (count $repos) -eq 0
        echo "lgr: no Git repos in $PWD"
        return 1
    end

    # Quitting lazygit returns to the list. Esc leaves the list.
    while true
        set -l repo (printf '%s\n' $repos | fzf --height=100% --prompt='repo > ' \
            --header='Enter: open in lazygit   Esc: shell' \
            --preview='git -C {} -c color.status=always status --short --branch; echo; git -C {} log --oneline --color=always -8' \
            --preview-window='down,60%')
        or return 0
        lazygit --path "$PWD/$repo"
    end
end
