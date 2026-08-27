# Aliases & Functions
alias g='git'
alias gap='git add -p'
alias gp='git push'
alias ll='ls -lhF'
alias lla='ll -a'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias .....='cd ../../../..'

function take() {
    mkdir -p "$1" && cd "$1"
}

function git_current_branch() {
    local ref
    ref=$(command git symbolic-ref --quiet HEAD 2>/dev/null)
    local ret=$?
    if [[ $ret != 0 ]]; then
        [[ $ret == 128 ]] && return
        ref=$(command git rev-parse --short HEAD 2>/dev/null) || return
    fi
    echo ${ref#refs/heads/}
}

function gclone() {
    repo=${1#(git@|https://)}
    repo=${repo%".git"}
    repo=${repo#*:}
    repo=${repo#*/}
    take "${HOME}/code/$repo"
    git clone $1 ${PWD} || git pull origin master
}

function br() {
    local BRANCH=$(git branch --sort=-committerdate | fzf | xargs)
    git switch $BRANCH
}
