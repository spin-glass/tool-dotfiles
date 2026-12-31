
# Added by Kiro CLI
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="${PATH:+$PATH:}$HOME/.local/bin" ;; esac

# Ghostty shell integration
if [[ -n "$GHOSTTY_RESOURCES_DIR" ]]; then
  source "$GHOSTTY_RESOURCES_DIR/shell-integration/zsh/ghostty-integration"
fi

# =============================================================================
# Tools
# =============================================================================
eval "$(/opt/homebrew/bin/mise activate zsh)"
export PATH="/Applications/quarto/bin:$PATH"
export EDITOR="zed -n --wait"

# Haskell (ghcup)
[ -f "$HOME/.ghcup/env" ] && . "$HOME/.ghcup/env"

# =============================================================================
# Terminal tab title - worktree対応
# =============================================================================
_set_tab_title() {
  local title
  if git rev-parse --is-inside-work-tree &>/dev/null; then
    local root branch
    root=$(git rev-parse --show-toplevel 2>/dev/null)
    branch=$(git branch --show-current 2>/dev/null)
    title="${root:t}"
    [[ -n "$branch" ]] && title="${title} (${branch})"
  else
    title="${PWD:t}"
  fi
  print -n "\e]2;${title}\a"
}

autoload -U add-zsh-hook
add-zsh-hook precmd _set_tab_title
add-zsh-hook chpwd _set_tab_title

# =============================================================================
# Prompt
# =============================================================================
eval "$(starship init zsh)"
eval "$(direnv hook zsh)"

# この機だけの設定（リポジトリには入れない）
[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"

# The following lines have been added by Docker Desktop to enable Docker CLI completions.
fpath=(/Users/toshi/.docker/completions $fpath)
autoload -Uz compinit
compinit
# End of Docker CLI completions

# Hermes Agent command
export PATH="$HOME/.local/bin:$PATH"

# >>> grok installer >>>
export PATH="$HOME/.grok/bin:$PATH"
fpath=(~/.grok/completions/zsh $fpath)
autoload -Uz compinit && compinit -C
if [[ -s ~/.grok/completions/zsh/_gork ]] && (( ${+functions[compdef]} )); then autoload -Uz _gork && compdef _gork gork; fi
# <<< grok installer <<<
