# Lines configured by zsh-newuser-install
HISTFILE=~/.histfile
HISTSIZE=11000
SAVEHIST=10000
bindkey -e
# End of lines configured by zsh-newuser-install
# The following lines were added by compinstall
zstyle :compinstall filename "~/.zshrc"

autoload -Uz compinit
compinit
# End of lines added by compinstall


autoload -Uz vcs_info
# set this to false when in big repos
zstyle ':vcs_info:*' check-for-changes true
zstyle ':vcs_info:*' enable git
zstyle ':vcs_info:*' stagedstr '+'
zstyle ':vcs_info:*' unstagedstr 'M'
zstyle ':vcs_info:*' formats '%F{magenta}[%F{cyan}%b%F{black}|%F{green}%c%F{yellow}%u%F{magenta}]%f'
zstyle ':vcs_info:git*+set-message:*' hooks obtain_git_untracked_changes
+vi-obtain_git_untracked_changes() {
  if [[ $(git rev-parse --is-inside-work-tree 2> /dev/null) == 'true' ]] && [[ $(git ls-files --other --directory --exclude-standard | sed q | wc -l | tr -d ' ') == 1 ]] ; then
  hook_com[unstaged]+='%F{red}U%f'
fi
}
precmd () {
    vcs_info
}
# needed for colors and stuff
setopt prompt_subst
RPROMPT='${vcs_info_msg_0_}%f'


autoload -Uz promptinit
promptinit

function setupPrompt() {
    local usercolor=""
    local hostcolor=""

    if [ "$(whoami)" = "root" ]; then
        usercolor="%F{196}"
    else
        usercolor="%F{33}"
    fi
    # pc1-3 green-yellowish, pc4-6 blue-purpleish
    case "$(hostname -s)" in
    pc1)
        hostcolor="%F{28}"
    ;;
    pc2)
        hostcolor="%F{10}"
    ;;
    pc3)
        hostcolor="%F{100}"
    ;;
    pc4)
        hostcolor="%F{21}"
    ;;
    pc5)
        hostcolor="%F{6}"
    ;;
    pc6)
        hostcolor="%F{165}"
    ;;
    *)
        hostcolor="%F{1}"
    ;;
    esac

    PROMPT="%B[%F{172}%?%f]${usercolor}%n%f@${hostcolor}%m%f:%F{172}%0~%k%f> "
}
setupPrompt

#alias ls='ls -la --color=auto --group-directories-first'
#alias grep='grep --color=auto'

# ctrl+up (see showkey -a)
bindkey "^\e[1;5A" history-beginning-search-backward
# ctrl+down
bindkey "^\e[1;5B" history-beginning-search-forward

setopt HIST_FIND_NO_DUPS        # Do not display a line previously found.
setopt HIST_REDUCE_BLANKS       # Remove superfluous blanks before recording entry.
