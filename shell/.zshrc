# --- history ---
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt hist_ignore_dups hist_ignore_space share_history inc_append_history extended_history hist_verify

# --- editing ---
set -o vi
setopt interactive_comments no_beep

# --- tools ---
export EDITOR="${EDITOR:-nvim}"
export VISUAL="$EDITOR"
export PAGER="less -R"
export BAT_THEME="velvet"

# shell completion
autoload -Uz compinit && compinit -i
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# --- aliases & tools ---
alias ls='eza --icons=auto --group-directories-first'
alias ll='eza -lh --icons=auto --group-directories-first --git'
alias la='eza -lah --icons=auto --group-directories-first --git'
alias tree='eza --tree --icons=auto --level=2'
alias grep='rg --color=auto --smart-case'
alias cat='bat --paging=never'
alias which='type -a'
alias ..='cd ..'
alias ...='cd ../..'
alias d='cd /'
alias v='nvim'
alias vi='nvim'
alias vim='nvim'

# fzf (dynamically themed by velvet/matugen)
export FZF_DEFAULT_COMMAND='fd --hidden --follow --exclude .git --exclude node_modules --exclude dist --exclude build'
export FZF_DEFAULT_OPTS="--height 40% --layout reverse --border --preview 'bat --color=always --style=numbers --line-range=:120 {}'"
[ -f ~/.config/fzf/velvet.sh ] && source ~/.config/fzf/velvet.sh
command -v fzf >/dev/null && eval "$(fzf --zsh)"

# zoxide smart cd
command -v zoxide >/dev/null && eval "$(zoxide init zsh)"

# --- starship prompt ---
command -v starship >/dev/null && eval "$(starship init zsh)"

# --- tmux ---
if command -v tmux >/dev/null 2>&1; then
  alias tl='tmux attach -t main 2>/dev/null || tmux new -A -s main'
fi
# --- word movement (Ctrl+Arrow) ---
bindkey -e
bindkey '^[[1;5D' backward-word 2>/dev/null
bindkey '^[[1;5C' forward-word 2>/dev/null

# --- word deletion (Ctrl+Backspace / Alt+Backspace) ---
bindkey '^[[127;5u' backward-kill-word 2>/dev/null
bindkey '^[[127;3u' backward-kill-word 2>/dev/null
bindkey '^[[8;5u' backward-kill-word 2>/dev/null
bindkey '^H' backward-kill-word
bindkey '^?^?' backward-kill-word 2>/dev/null

# Ctrl+Delete = delete word forward
bindkey '^[[3;5u' forward-kill-word 2>/dev/null
bindkey '^[[3;3u' forward-kill-word 2>/dev/null

# Make `history -c` / `history clear` permanently wipe zsh history
history() {
  case "${1:-}" in
    -c|clear)
      local hf="${HISTFILE:-$HOME/.zsh_history}"
      fc -p /dev/null
      : > "$hf"
      HISTFILE="$hf"
      print "Terminal history cleared permanently."
      return 0
      ;;
  esac
  fc -l "$@"
}
