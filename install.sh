#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/scripts/utils.sh"

# 1. OS Boundary Check
if [[ "$OSTYPE" != "linux-gnu"* ]]; then
  log_error "This script is intended for Linux (including WSL2) only."
  log_info "For Windows host setup, run: powershell -ExecutionPolicy Bypass -File windows/bootstrap.ps1"
  exit 1
fi

# 2. Pre-flight Checks
for dep in curl git; do
  if ! command -v "$dep" >/dev/null 2>&1; then
    log_error "$dep is required but not installed. Please install it first."
    exit 1
  fi
done

# 3. Authenticate sudo upfront only when APT system layer will run
if is_debian_family; then
  log_info "Please authenticate for sudo access (APT & Docker setup):"
  sudo -v
  # Keep sudo alive in the background
  while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &
fi

log_info "[1/6] Configuring OS packages & Docker..."
bash "$SCRIPT_DIR/scripts/install-system.sh"

log_info "[2/6] Installing Oh My Zsh..."
bash "$SCRIPT_DIR/scripts/install-ohmyzsh.sh"

log_info "[3/6] Installing Zsh plugins..."
bash "$SCRIPT_DIR/scripts/install-plugins.sh"

log_info "[4/6] Deploying configuration files (managed copy with backups)..."
bash "$SCRIPT_DIR/scripts/deploy-configs.sh"

log_info "[5/6] Installing mise and base runtimes (node, bun, uv)..."
if ! command -v mise >/dev/null 2>&1 && [ ! -x "$HOME/.local/bin/mise" ]; then
  curl -fsSL https://mise.run | sh
fi
MISE_BIN="$(command -v mise 2>/dev/null || echo "$HOME/.local/bin/mise")"
(cd "$HOME" && "$MISE_BIN" install)

log_info "[6/6] Verifying VS Code extensions..."
bash "$SCRIPT_DIR/scripts/install-vscode-extensions.sh"

log_success "Done! Workstation bootstrap complete."
log_info "Next steps:"
echo "  - Verify environment:          bash scripts/doctor.sh"
echo "  - Check config drift anytime:  bash scripts/deploy-configs.sh --diff"
echo "  - Optional cloud CLIs:         bash scripts/install-cloud-tools.sh"
