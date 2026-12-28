#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
source "$SCRIPT_DIR/utils.sh"

export PATH="$HOME/.local/share/mise/shims:$HOME/.local/bin:$HOME/.bun/bin:$HOME/.fly/bin:$PATH"

echo "🔍 Running environment health check..."

if is_wsl; then
  echo "ℹ️  Environment: WSL2 (${WSL_DISTRO_NAME:-Linux})"
else
  echo "ℹ️  Environment: Native Linux"
fi

if is_debian_family; then
  echo "ℹ️  Package Manager: APT (Debian/Ubuntu-family)"
else
  echo "ℹ️  Package Manager: Non-Debian Linux (user-space portable mode)"
fi

# 1. Shell
if [[ "${SHELL:-}" != *"zsh"* ]]; then
  echo "⚠️  Zsh is not your default shell (currently ${SHELL:-unknown})."
else
  echo "✅ Zsh is the default shell."
fi

# 2. Oh My Zsh & Plugins
if [ -d "$HOME/.oh-my-zsh" ]; then
  echo "✅ Oh My Zsh is installed."
else
  echo "❌ Oh My Zsh directory not found."
fi

ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
for plugin in zsh-autosuggestions zsh-syntax-highlighting zoxide; do
  if [ -d "$ZSH_CUSTOM/plugins/$plugin" ]; then
    echo "✅ Zsh plugin '$plugin' is installed."
  else
    echo "❌ Zsh plugin '$plugin' is missing."
  fi
done

# 3. Managed Config Sync Check (copy-based, no symlinks)
check_managed_file() {
  local rel_src="$1"
  local dest="$2"
  local src="$DOTFILES_DIR/$rel_src"

  if [ -L "$dest" ]; then
    echo "⚠️  $dest is still a symlink (run 'bash scripts/deploy-configs.sh' to migrate to managed copy)."
  elif [ ! -f "$dest" ]; then
    echo "❌ $dest is missing (expected from $rel_src)."
  elif ! cmp -s "$src" "$dest"; then
    echo "⚠️  $dest differs from $rel_src (run 'bash scripts/deploy-configs.sh --diff' to inspect)."
  else
    echo "✅ Managed config in sync: $dest"
  fi
}

check_managed_file "zsh/.zshenv" "$HOME/.zshenv"
check_managed_file "zsh/.zshrc" "$HOME/.zshrc"
check_managed_file "zsh/aliases.zsh" "$HOME/.aliases"
check_managed_file "zsh/functions.zsh" "$HOME/.functions"
check_managed_file "git/.gitconfig" "$HOME/.gitconfig"
check_managed_file "mise.toml" "$HOME/.config/mise/config.toml"

if ! is_wsl; then
  check_managed_file "xdg/user-dirs.dirs" "$HOME/.config/user-dirs.dirs"
  check_managed_file "vscode/settings.json" "$HOME/.config/Code/User/settings.json"
fi

if [ -e "$HOME/.env" ]; then
  echo "⚠️  ~/.env exists in HOME and may collide with dotenv loaders."
fi

# 4. mise & Base Runtimes
if command -v mise >/dev/null 2>&1; then
  MISE_VER="$(cd /tmp && mise --version 2>/dev/null || echo "installed")"
  echo "✅ mise is installed ($MISE_VER)."
else
  echo "❌ mise is not in PATH."
fi

for tool in node bun uv; do
  if command -v "$tool" >/dev/null 2>&1; then
    echo "✅ Base runtime '$tool' is available ($(command -v "$tool"))."
  else
    echo "⚠️  Base runtime '$tool' is not in PATH (run 'mise install')."
  fi
done

# 5. Core CLI Utilities
for cli in git gh rg fzf jq; do
  if command -v "$cli" >/dev/null 2>&1; then
    echo "✅ Core CLI '$cli' is installed."
  else
    echo "❌ Core CLI '$cli' is missing."
  fi
done

if command -v bat >/dev/null 2>&1 || command -v batcat >/dev/null 2>&1; then
  echo "✅ Core CLI 'bat' is installed."
else
  echo "❌ Core CLI 'bat' (or 'batcat') is missing."
fi

if command -v fd >/dev/null 2>&1 || command -v fdfind >/dev/null 2>&1; then
  echo "✅ Core CLI 'fd' is installed."
else
  echo "❌ Core CLI 'fd' (or 'fdfind') is missing."
fi

# 6. Docker
if command -v docker >/dev/null 2>&1; then
  echo "✅ Docker is installed ($(docker --version))."
  if id -nG "$USER" | grep -qw "docker"; then
    echo "✅ User $USER belongs to the docker group."
  else
    echo "⚠️  User $USER is not in the docker group."
  fi
else
  echo "❌ Docker is not installed."
fi

if is_wsl; then
  if [ "$(ps -p 1 -o comm= 2>/dev/null || true)" = "systemd" ]; then
    echo "✅ WSL2 systemd is active (PID 1)."
  else
    echo "⚠️  WSL2 systemd is not PID 1; native docker-ce requires systemd=true in /etc/wsl.conf."
  fi
fi

# 7. VS Code (Native Linux only; managed on Windows host for WSL2)
if ! is_wsl; then
  if command -v code >/dev/null 2>&1; then
    RAW_PATH="$(command -v code)"
    RESOLVED_PATH="$(readlink -f "$RAW_PATH" 2>/dev/null || echo "$RAW_PATH")"
    if [[ "$RAW_PATH" == *"/snap/"* ]] || [[ "$RESOLVED_PATH" == *"/snap"* ]]; then
      echo "⚠️  VS Code is installed via Snap ($RAW_PATH). Native vendor repo is recommended."
    else
      echo "✅ VS Code is installed natively ($RAW_PATH)."
    fi
  else
    echo "❌ VS Code ('code') is not installed."
  fi
fi

echo "Done."
