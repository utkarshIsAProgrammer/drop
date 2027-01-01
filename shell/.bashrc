# velvet · Fast minimal Arch shell

[[ $- != *i* ]] && return

export PATH="$HOME/.local/bin:$PATH"
export EDITOR="nvim"
export VISUAL="nvim"
export PAGER="less"

HISTSIZE=5000
HISTFILESIZE=10000
HISTCONTROL=ignoreboth:erasedups
shopt -s histappend checkwinsize

alias ls='ls --color=auto --group-directories-first'
alias ll='ls -lah --color=auto --group-directories-first'
alias grep='grep --color=auto'
alias df='df -h'
alias free='free -h'
alias ..='cd ..'
alias ...='cd ../..'
alias m='minimal'
alias wall='velvet-wall'
alias up='sudo pacman -Syu'
alias q='exit'

PS1='\[\e[90m\]\w \[\e[97m\]❯\[\e[0m\] '

y() {
    local tmp cwd
    tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
    yazi "$@" --cwd-file="$tmp"
    if cwd="$(cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
        builtin cd -- "$cwd" || return
    fi
    rm -f -- "$tmp"
}

# --- productivity (added) ---
export EDITOR="${EDITOR:-nvim}"
export PAGER="less -R"
alias ls='eza --icons=auto --group-directories-first'
alias ll='eza -lh --icons=auto --group-directories-first --git'
alias la='eza -lah --icons=auto --group-directories-first --git'
alias grep='rg --color=auto --smart-case'
alias cat='bat --paging=never'
alias tree='eza --tree --icons=auto --level=2'
alias ..='cd ..'
alias ...='cd ../..'
alias v='nvim'
command -v zoxide >/dev/null && eval "$(zoxide init bash)"
command -v fzf >/dev/null && eval "$(fzf --bash 2>/dev/null)"
command -v starship >/dev/null && eval "$(starship init bash)"

# word-delete keybindings (Ctrl+Backspace / Alt+Backspace / Ctrl+W)
bind '"\e[127;5u": kill-word' 2>/dev/null
bind '"\C-h": kill-word' 2>/dev/null
bind '"\e[127;3u": kill-word' 2>/dev/null
bind '"\e[3~": kill-word' 2>/dev/null

# Ctrl+Delete = delete word forward
bind '"\e[3;5u": kill-word' 2>/dev/null
bind '"\e[3;3u": kill-word' 2>/dev/null
bind '"\e[3~": kill-word' 2>/dev/null

# Make `history -c` / `history clear` permanently wipe bash history
history() {
  case "${1:-}" in
    -c|clear)
      local hf="${HISTFILE:-$HOME/.bash_history}"
      builtin history -c
      : > "$hf"
      builtin history -w "$hf"
      echo "Terminal history cleared permanently."
      return 0
      ;;
  esac
  builtin history "$@"
}
