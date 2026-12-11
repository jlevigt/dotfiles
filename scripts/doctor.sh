#!/usr/bin/env bash
set -euo pipefail

echo "🔍 Running environment health check..."

# 1. Check shell
if [[ "$SHELL" != *"zsh"* ]]; then
  echo "❌ Zsh is not your default shell (currently $SHELL)."
else
  echo "✅ Zsh is the default shell."
fi

# 2. Check mise
if command -v mise >/dev/null 2>&1; then
  echo "✅ mise is installed."
else
  echo "❌ mise is not in your PATH."
fi

# Check mise symlink
MISE_CONFIG="$HOME/.config/mise/config.toml"
if [ -L "$MISE_CONFIG" ]; then
  echo "✅ mise config is properly symlinked: $(readlink -f "$MISE_CONFIG")."
else
  echo "⚠️ mise config ($MISE_CONFIG) is not a symlink to dotfiles."
fi

# 3. Check Oh My Zsh
if [ -d "$HOME/.oh-my-zsh" ]; then
  echo "✅ Oh My Zsh is installed."
else
  echo "❌ Oh My Zsh directory not found."
fi

# 4. Check Zsh Plugins
ZSH_CUSTOM=${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}
plugins=("zsh-autosuggestions" "zsh-syntax-highlighting" "zoxide")

for plugin in "${plugins[@]}"; do
  if [ -d "$ZSH_CUSTOM/plugins/$plugin" ]; then
    echo "✅ Plugin $plugin is installed."
  else
    echo "❌ Plugin $plugin is missing."
  fi
done

# 5. Check Editor Configuration
GIT_EDITOR="$(git config --get core.editor || true)"
if [[ "$GIT_EDITOR" == *"code"* ]]; then
  echo "✅ Git editor is configured to VS Code ($GIT_EDITOR)."
else
  echo "⚠️ Git editor is not set to VS Code (currently: $GIT_EDITOR)."
fi

# 6. Check VS Code Native vs Snap & Settings Symlink
if command -v code >/dev/null 2>&1; then
  RAW_PATH="$(command -v code)"
  RESOLVED_PATH="$(readlink -f "$RAW_PATH")"
  if [[ "$RAW_PATH" == *"/snap/"* ]] || [[ "$RESOLVED_PATH" == *"/snap"* ]]; then
    echo "⚠️ VS Code is installed via Snap ($RAW_PATH). Native APT is recommended."
  else
    echo "✅ VS Code is installed natively ($RAW_PATH)."
  fi
else
  echo "❌ VS Code ('code') is not installed."
fi

VSCODE_SETTINGS="$HOME/.config/Code/User/settings.json"
if [ -L "$VSCODE_SETTINGS" ]; then
  echo "✅ VS Code settings are properly symlinked: $(readlink -f "$VSCODE_SETTINGS")."
else
  echo "⚠️ VS Code settings ($VSCODE_SETTINGS) are not symlinked to dotfiles."
fi

# 7. Check Docker
if command -v docker >/dev/null 2>&1; then
  echo "✅ Docker is installed ($(docker --version))."
  if id -nG "$USER" | grep -qw "docker"; then
    echo "✅ User $USER belongs to the docker group."
  else
    echo "⚠️ User $USER is not in the docker group."
  fi
else
  echo "❌ Docker is not installed."
fi

# 8. Check GitHub CLI
if command -v gh >/dev/null 2>&1; then
  echo "✅ GitHub CLI is installed ($(gh --version | head -n1))."
else
  echo "❌ GitHub CLI ('gh') is not installed."
fi

# 9. Check Embedded Development Tools
if command -v arm-none-eabi-gcc >/dev/null 2>&1; then
  echo "✅ ARM GCC toolchain is installed ($(arm-none-eabi-gcc --version | head -n1))."
else
  echo "❌ ARM GCC toolchain is missing."
fi

if command -v pio >/dev/null 2>&1; then
  echo "✅ PlatformIO is installed ($(pio --version))."
else
  echo "⚠️ PlatformIO ('pio') is not found in PATH."
fi

# 10. Check Antigravity CLI (agy)
if command -v agy >/dev/null 2>&1; then
  echo "✅ Antigravity CLI (agy) is installed ($(agy --version 2>&1 | head -n1))."
else
  echo "⚠️ Antigravity CLI ('agy') is not found in PATH."
fi

# 11. Check Cloud & Messaging CLI Tools
if command -v oci >/dev/null 2>&1; then
  echo "✅ OCI CLI is installed ($(oci --version 2>&1 | head -n1))."
else
  echo "⚠️ OCI CLI ('oci') is not found in PATH."
fi

if command -v flyctl >/dev/null 2>&1 || [ -x "$HOME/.fly/bin/flyctl" ]; then
  echo "✅ flyctl is installed ($("$HOME/.fly/bin/flyctl" version 2>&1 | head -n1))."
else
  echo "⚠️ flyctl is not installed."
fi

if command -v cloudamqp >/dev/null 2>&1; then
  echo "✅ cloudamqp CLI is installed ($(cloudamqp --version 2>&1 | head -n1))."
else
  echo "⚠️ cloudamqp CLI is not found in PATH."
fi

echo "Done."
