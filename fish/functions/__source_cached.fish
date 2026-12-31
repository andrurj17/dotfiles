function __source_cached --description 'Load a tool\'s fish setup from a saved copy instead of running the tool every time'
    # Usage: __source_cached <tool> <arguments that print its fish setup>
    set -l bin (path resolve (command -s $argv[1])); or return 1
    set -q XDG_CACHE_HOME; and set -l dir $XDG_CACHE_HOME/fish-init; or set -l dir ~/.cache/fish-init

    # Homebrew paths contain the version, so an upgrade gets a new copy.
    # Editing config.fish also refreshes it.
    set -l file $dir/(string replace -a / _ -- $bin).fish
    if not test -s $file; or test $__fish_config_dir/config.fish -nt $file
        command mkdir -p $dir
        if command $argv >$file.$fish_pid; and test -s $file.$fish_pid
            command mv -f $file.$fish_pid $file
        else
            command rm -f $file.$fish_pid
            command $argv | source
            return
        end
    end
    source $file
end
