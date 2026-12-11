#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/utils.sh"

log_info "Installing additional CLI tools (oci-cli, flyctl, cloudamqp)..."

# 1. OCI CLI via pipx
if command -v pipx >/dev/null 2>&1; then
  if pipx list | grep -q "package oci-cli"; then
    log_info "OCI CLI is already installed via pipx."
  else
    log_info "Installing OCI CLI via pipx..."
    pipx install oci-cli
    pipx ensurepath || true
    log_success "OCI CLI installed successfully."
  fi
else
  log_error "pipx is not installed. Please run install-apt.sh first."
fi

# 2. Fly.io CLI (flyctl)
if command -v flyctl >/dev/null 2>&1 || [ -x "$HOME/.fly/bin/flyctl" ]; then
  log_info "flyctl is already installed."
else
  log_info "Installing flyctl..."
  curl -fsSL https://fly.io/install.sh | sh
  log_success "flyctl installed successfully."
fi

# 3. CloudAMQP CLI
if command -v cloudamqp >/dev/null 2>&1 || [ -x "$HOME/.local/bin/cloudamqp" ]; then
  log_info "cloudamqp CLI is already installed."
else
  log_info "Installing cloudamqp CLI..."
  ARCH="$(dpkg --print-architecture)"
  TMP_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_DIR"' EXIT

  DOWNLOAD_URL="https://github.com/cloudamqp/cli/releases/latest/download/cloudamqp-linux-${ARCH}.tar.gz"
  curl -fsSL "$DOWNLOAD_URL" -o "$TMP_DIR/cloudamqp.tar.gz"
  tar -xzf "$TMP_DIR/cloudamqp.tar.gz" -C "$TMP_DIR"

  mkdir -p "$HOME/.local/bin"
  install -m 0755 "$TMP_DIR/cloudamqp" "$HOME/.local/bin/cloudamqp"
  log_success "cloudamqp CLI installed successfully."
fi

log_success "Additional CLI tools configured."
