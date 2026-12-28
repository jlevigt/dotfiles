export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="robbyrussell"

plugins=(git docker fzf zoxide zsh-autosuggestions zsh-syntax-highlighting)

source "$ZSH/oh-my-zsh.sh"

# Aliases & Functions (~/.zshenv handles universal PATH & env vars)
source ~/.aliases 2>/dev/null || true
source ~/.functions 2>/dev/null || true

# Mise interactive hook
if command -v mise >/dev/null 2>&1; then
  eval "$(mise activate zsh)"
fi

# Machine-local interactive overrides (not managed by dotfiles)
[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"
