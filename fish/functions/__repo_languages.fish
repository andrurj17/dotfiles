function __repo_languages --description 'Set STARSHIP_LANG to the languages of this repo and the versions in use' \
    --on-variable PWD --on-variable JAVA_HOME --on-variable nvm_current_version --on-variable VIRTUAL_ENV
    # Look from here up to the top of the repo. Outside a repo, only look here.
    set -l dirs
    set -l dir $PWD
    while true
        set -a dirs $dir
        test -e $dir/.git; and break
        if test "$dir" = "$HOME"; or test "$dir" = /
            set dirs $PWD
            break
        end
        set dir (path dirname $dir)
    end

    # Versions come from files and folder names, so nothing has to be started.
    set -l labels
    if path is -d $dirs/grails-app
        set -l v (path basename (path resolve "$GRAILS_HOME") | string match -r '^\d+(?:\.\d+)+')
        set -a labels (string trim \ue775" $v")
    end
    if path is $dirs/{pom.xml,build.gradle,build.gradle.kts,settings.gradle,settings.gradle.kts,.sdkmanrc,grails-app}
        set -l v
        if test -r "$JAVA_HOME/release"
            set v (string match -rg '^JAVA_VERSION="([^"]+)"' < $JAVA_HOME/release)
        end
        set -a labels (string trim \ue738" $v[1]")
    end
    if path is $dirs/package.json
        set -a labels (string trim \ue718" "(__tool_version node))
    end
    if path is $dirs/{pyproject.toml,requirements.txt,setup.py,Pipfile,uv.lock}
        set -a labels (string trim \ue73c" "(__tool_version python3))
    end
    if path is $dirs/go.mod
        set -a labels (string trim \ue627" "(__tool_version go))
    end
    path is $dirs/Cargo.toml; and set -a labels \ue7a8" Rust"
    path is $dirs/Gemfile; and set -a labels \ue739" Ruby"
    path is $dirs/Package.swift; and set -a labels \ue755" Swift"

    if set -q labels[1]
        set -gx STARSHIP_LANG (string join "  " $labels)
    else
        set -e STARSHIP_LANG
    end
end

function __tool_version --argument-names tool --description 'Read a version from the folder a tool is installed in'
    set -l bin (command -s $tool); or return
    set -l v (string match -r '\d+\.\d+(?:\.\d+)?(?=[^/]*/(?:libexec/|Frameworks/.*)?bin/)' (path resolve $bin))
    echo $v[1]
end
