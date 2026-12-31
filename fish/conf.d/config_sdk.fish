# SDKMAN's standard folder is used by default. The Homebrew one is only for a Mac
# that has it and whose JDKs haven't been copied to ~/.sdkman yet.
if not test -d ~/.sdkman/candidates/java; and test -d /opt/homebrew/opt/SDKMAN-cli/libexec
    set -g __sdkman_custom_dir /opt/homebrew/opt/SDKMAN-cli/libexec
else
    set -g __sdkman_custom_dir ~/.sdkman
end
# Without SDKMAN there is nothing to load
test -s $__sdkman_custom_dir/bin/sdkman-init.sh; or set -e __sdkman_custom_dir
