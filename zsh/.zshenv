# Universal Zsh Environment (sourced for interactive & non-interactive shells)
export PATH="$HOME/.local/share/mise/shims:$HOME/.local/bin:$HOME/.bun/bin:$HOME/.fly/bin:$PATH"

# Editor (portable fallback when VS Code is unavailable, e.g. headless Linux)
if command -v code >/dev/null 2>&1; then
  export EDITOR="code --wait"
  export VISUAL="code --wait"
elif command -v vim >/dev/null 2>&1; then
  export EDITOR="vim"
  export VISUAL="vim"
elif command -v nano >/dev/null 2>&1; then
  export EDITOR="nano"
  export VISUAL="nano"
fi

# Language / Locale
export LANG="en_US.UTF-8"
export LC_COLLATE="C.UTF-8"

# Tool-specific environment variables
export FLYCTL_INSTALL="$HOME/.fly"
export FZF_DEFAULT_COMMAND='rg --files --hidden --follow --glob "!.git/*"'

# Machine-local environment overrides (not managed by dotfiles)
[ -f "$HOME/.zshenv.local" ] && source "$HOME/.zshenv.local"
