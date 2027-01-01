# word-delete keybindings for any interactive zsh (incl. kitty login shells)
if [[ -o interactive ]]; then
  bindkey -e
  # Ctrl+Backspace / Alt+Backspace / Ctrl+H -> delete word backward
  for seq in '^[[127;5u' '^[[127;3u' '^[[8;5u' '^H' '^?^?'; do
    bindkey "$seq" backward-kill-word 2>/dev/null
  done
  # Ctrl+Delete -> delete word forward
  for seq in '^[[3;5u' '^[[3;3u'; do
    bindkey "$seq" forward-kill-word 2>/dev/null
  done
  # Ctrl+Arrow -> move by word
  bindkey '^[[1;5D' backward-word 2>/dev/null
  bindkey '^[[1;5C' forward-word 2>/dev/null
fi
export PATH="$HOME/.local/bin:$PATH"
