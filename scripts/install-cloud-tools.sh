#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/utils.sh"

export PATH="$HOME/.local/share/mise/shims:$HOME/.local/bin:$HOME/.bun/bin:$HOME/.fly/bin:$PATH"

log_info "Installing optional Cloud & DevOps CLIs (oci-cli, flyctl, cloudamqp, neonctl, vercel, resend-cli, wrangler)..."

# 1. OCI CLI via uv tool (Python CLI standard)
if command -v uv >/dev/null 2>&1; then
  if uv tool list 2>/dev/null | grep -q "^oci-cli "; then
    log_info "oci-cli is already installed via uv tool."
  else
    log_info "Installing oci-cli via uv tool..."
    uv tool install oci-cli
    log_success "oci-cli installed successfully."
  fi
else
  log_warn "uv not found in PATH; install base mise runtimes first ('mise install'). Skipping oci-cli."
fi

# 2. Fly.io CLI (flyctl) via official installer
if command -v flyctl >/dev/null 2>&1 || [ -x "$HOME/.fly/bin/flyctl" ]; then
  log_info "flyctl is already installed."
else
  log_info "Installing flyctl..."
  curl -fsSL https://fly.io/install.sh | sh
  log_success "flyctl installed successfully."
fi

# 3. CloudAMQP CLI via official GitHub release binary
if command -v cloudamqp >/dev/null 2>&1 || [ -x "$HOME/.local/bin/cloudamqp" ]; then
  log_info "cloudamqp CLI is already installed."
else
  log_info "Installing cloudamqp CLI..."
  ARCH="$(normalize_arch)"
  TMP_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_DIR"' EXIT

  DOWNLOAD_URL="https://github.com/cloudamqp/cli/releases/latest/download/cloudamqp-linux-${ARCH}.tar.gz"
  curl -fsSL "$DOWNLOAD_URL" -o "$TMP_DIR/cloudamqp.tar.gz"
  tar -xzf "$TMP_DIR/cloudamqp.tar.gz" -C "$TMP_DIR"

  mkdir -p "$HOME/.local/bin"
  install -m 0755 "$TMP_DIR/cloudamqp" "$HOME/.local/bin/cloudamqp"
  log_success "cloudamqp CLI installed successfully."
fi

# 4. Global JS/TS Cloud CLIs via bun (JS CLI standard)
if command -v bun >/dev/null 2>&1; then
  log_info "Ensuring global Bun cloud CLIs (neonctl, vercel, resend-cli, wrangler)..."
  bun add -g neonctl vercel resend-cli wrangler
  log_success "Global Bun cloud CLIs verified."
else
  log_warn "bun not found in PATH; install base mise runtimes first ('mise install'). Skipping Bun CLIs."
fi

log_success "Optional Cloud & DevOps CLIs configured."
