function y --wraps=yazi --description 'Open yazi, and cd to the folder you were in when you quit'
    set -l tmp (mktemp -t yazi-cwd.XXXXXX)
    command yazi $argv --cwd-file="$tmp"
    set -l dir (command cat -- "$tmp")
    if test -n "$dir"; and test "$dir" != "$PWD"; and test -d "$dir"
        builtin cd -- "$dir"
    end
    command rm -f -- "$tmp"
end
