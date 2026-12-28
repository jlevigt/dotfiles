#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/utils.sh"

EXTENSIONS_FILE="$SCRIPT_DIR/../vscode/extensions.txt"

if is_wsl; then
  log_info "WSL2 detected: skipping Linux VS Code extensions (run windows/bootstrap.ps1 on the Windows host instead)."
  exit 0
fi

if ! command -v code >/dev/null 2>&1; then
  log_info "VS Code ('code') not found. Skipping extension installation."
  exit 0
fi

if [ ! -f "$EXTENSIONS_FILE" ]; then
  log_info "Extensions file not found at $EXTENSIONS_FILE. Skipping."
  exit 0
fi

log_info "Installing VS Code extensions..."

INSTALLED_EXTENSIONS="$(code --list-extensions 2>/dev/null || true)"

while IFS= read -r ext || [ -n "$ext" ]; do
  # Trim whitespace and skip comments or empty lines
  ext="$(echo "$ext" | xargs)"
  [[ -z "$ext" || "$ext" =~ ^# ]] && continue

  if echo "$INSTALLED_EXTENSIONS" | grep -qxi "$ext"; then
    log_info "Extension already installed: $ext"
  else
    log_info "Installing extension: $ext"
    code --install-extension "$ext" --force || true
  fi
done < "$EXTENSIONS_FILE"

log_success "VS Code extensions verified."
