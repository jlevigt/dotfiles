#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/utils.sh"

# 1. Setup Docker APT Repository
if [ ! -f /etc/apt/keyrings/docker.asc ] || [ ! -f /etc/apt/sources.list.d/docker.list ]; then
  log_info "Configuring official Docker repository..."
  sudo install -m 0755 -d /etc/apt/keyrings
  sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  sudo chmod a+r /etc/apt/keyrings/docker.asc
  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
    $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
    sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
fi

# 2. Setup VS Code APT Repository (avoiding Snap)
if [ ! -f /etc/apt/keyrings/packages.microsoft.gpg ] || [ ! -f /etc/apt/sources.list.d/vscode.list ]; then
  log_info "Configuring official Microsoft VS Code repository..."
  sudo install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor | sudo tee /etc/apt/keyrings/packages.microsoft.gpg > /dev/null
  sudo chmod a+r /etc/apt/keyrings/packages.microsoft.gpg
  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/code stable main" | \
    sudo tee /etc/apt/sources.list.d/vscode.list > /dev/null
fi

PACKAGES=(
  # Build & Development Core
  build-essential
  pkg-config
  software-properties-common
  ca-certificates
  gnupg
  lsb-release
  curl
  wget
  git
  gh
  unzip
  zip

  # Editor & IDE
  code

  # Docker & Containers
  docker-ce
  docker-ce-cli
  containerd.io
  docker-buildx-plugin
  docker-compose-plugin

  # Embedded Development Toolchain
  gcc-arm-none-eabi
  binutils-arm-none-eabi
  gdb-multiarch
  pipx

  # Shell & Terminal Utilities
  zsh
  flatpak
  htop
  btop
  tree
  jq
  ripgrep
  fd-find
  bat
  fzf
  strace
  ltrace
  net-tools
  iproute2
  dnsutils
  openssh-client
  httpie
)

log_info "Updating APT repositories..."
sudo apt update -yqq

MISSING_PACKAGES=()
for pkg in "${PACKAGES[@]}"; do
  if ! dpkg -s "$pkg" >/dev/null 2>&1; then
    MISSING_PACKAGES+=("$pkg")
  fi
done

if [ ${#MISSING_PACKAGES[@]} -eq 0 ]; then
  log_success "All APT packages are already installed."
else
  log_info "Installing missing APT packages: ${MISSING_PACKAGES[*]}"
  sudo apt install -yqq "${MISSING_PACKAGES[@]}"
  log_success "APT packages installed successfully."
fi

# 3. Docker User Permissions
if getent group docker >/dev/null 2>&1; then
  if ! id -nG "$USER" | grep -qw "docker"; then
    log_info "Adding $USER to the docker group..."
    sudo usermod -aG docker "$USER"
    log_info "User $USER added to docker group."
  fi
fi
