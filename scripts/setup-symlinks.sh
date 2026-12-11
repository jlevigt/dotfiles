#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

ln -sf "$DOTFILES_DIR/zsh/.zshrc" "$HOME/.zshrc"
ln -sf "$DOTFILES_DIR/zsh/env.zsh" "$HOME/.env"
ln -sf "$DOTFILES_DIR/zsh/aliases.zsh" "$HOME/.aliases"
ln -sf "$DOTFILES_DIR/zsh/functions.zsh" "$HOME/.functions"
ln -sf "$DOTFILES_DIR/git/.gitconfig" "$HOME/.gitconfig"

mkdir -p "$HOME/.config/mise"
ln -sf "$DOTFILES_DIR/mise.toml" "$HOME/.config/mise/config.toml"

mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
chmod 600 "$DOTFILES_DIR/ssh/config"
ln -sf "$DOTFILES_DIR/ssh/config" "$HOME/.ssh/config"

mkdir -p "$HOME/.config"
ln -sf "$DOTFILES_DIR/xdg/user-dirs.dirs" "$HOME/.config/user-dirs.dirs"

mkdir -p "$HOME/.config/Code/User"
ln -sf "$DOTFILES_DIR/vscode/settings.json" "$HOME/.config/Code/User/settings.json"

# Create local bin symlinks for Debian-specific tool names
mkdir -p "$HOME/.local/bin"
if command -v batcat >/dev/null 2>&1 && ! command -v bat >/dev/null 2>&1; then
  ln -sf "$(command -v batcat)" "$HOME/.local/bin/bat"
fi
if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
  ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
fi
