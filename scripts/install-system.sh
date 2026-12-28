#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/utils.sh"

# Non-Debian Linux fallback: print required OS packages and continue user-space setup
if ! is_debian_family; then
  log_warn "Non-Debian/Ubuntu Linux detected (apt-get not found)."
  log_info "Please install these core OS packages with your distro's package manager:"
  echo "  - Core:     git curl wget zsh unzip zip ca-certificates gnupg base-devel/build tools"
  echo "  - CLIs:     gh ripgrep fd bat fzf jq zoxide htop btop tree httpie openssh"
  echo "  - Docker:   docker (docker-ce / docker-compose / docker-buildx)"
  if ! is_wsl; then
    echo "  - Desktop:  code (VS Code native repo) flatpak"
  fi
  log_info "Continuing with user-space setup (Oh My Zsh, mise, configs)..."
  exit 0
fi

# Detect Debian vs Ubuntu for Docker APT repository URL
DISTRO_ID="ubuntu"
DISTRO_CODENAME=""
if [ -r /etc/os-release ]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  case "${ID:-ubuntu}" in
    debian) DISTRO_ID="debian" ;;
    ubuntu|pop|linuxmint|elementary) DISTRO_ID="ubuntu" ;;
    *) DISTRO_ID="ubuntu" ;;
  esac
  DISTRO_CODENAME="${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}"
fi

# 1. Setup Official Docker APT Repository
if [ ! -f /etc/apt/keyrings/docker.asc ] || [ ! -f /etc/apt/sources.list.d/docker.list ]; then
  if [ -z "$DISTRO_CODENAME" ]; then
    log_warn "Could not determine Debian/Ubuntu codename from /etc/os-release; skipping Docker APT repo setup."
  else
    log_info "Configuring official Docker repository ($DISTRO_ID/$DISTRO_CODENAME)..."
    sudo install -m 0755 -d /etc/apt/keyrings
    sudo curl -fsSL "https://download.docker.com/linux/${DISTRO_ID}/gpg" -o /etc/apt/keyrings/docker.asc
    sudo chmod a+r /etc/apt/keyrings/docker.asc
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/${DISTRO_ID} \
      ${DISTRO_CODENAME} stable" | \
      sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
  fi
fi

# 2. Setup Official Microsoft VS Code APT Repository (native Linux only; avoid Snap)
if ! is_wsl; then
  if [ ! -f /etc/apt/keyrings/packages.microsoft.gpg ] || [ ! -f /etc/apt/sources.list.d/vscode.list ]; then
    log_info "Configuring official Microsoft VS Code repository..."
    sudo install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor | sudo tee /etc/apt/keyrings/packages.microsoft.gpg > /dev/null
    sudo chmod a+r /etc/apt/keyrings/packages.microsoft.gpg
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/code stable main" | \
      sudo tee /etc/apt/sources.list.d/vscode.list > /dev/null
  fi
else
  log_info "WSL2 detected: skipping native Linux VS Code & Flatpak (managed on Windows host)."
fi

PACKAGES=(
  # Build & Development Core
  build-essential
  pkg-config
  ca-certificates
  gnupg
  lsb-release
  curl
  wget
  git
  gh
  unzip
  zip

  # Docker & Containers
  docker-ce
  docker-ce-cli
  containerd.io
  docker-buildx-plugin
  docker-compose-plugin

  # Shell & Core Terminal Utilities
  zsh
  htop
  btop
  tree
  jq
  ripgrep
  fd-find
  bat
  fzf
  zoxide
  strace
  ltrace
  net-tools
  iproute2
  dnsutils
  openssh-client
  httpie
)

if ! is_wsl; then
  PACKAGES+=(
    code
    flatpak
  )
fi

log_info "Updating APT repositories..."
sudo apt-get update -yqq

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
  sudo apt-get install -yqq "${MISSING_PACKAGES[@]}"
  log_success "APT packages installed successfully."
fi

# 3. Docker User Permissions
if getent group docker >/dev/null 2>&1; then
  if ! id -nG "$USER" | grep -qw "docker"; then
    log_info "Adding $USER to the docker group..."
    sudo usermod -aG docker "$USER"
    log_info "User $USER added to docker group (re-login required to take effect)."
  fi
fi

# 4. WSL2 systemd reminder for native docker-ce
if is_wsl; then
  if [ "$(ps -p 1 -o comm= 2>/dev/null || true)" != "systemd" ]; then
    log_warn "systemd does not appear to be PID 1 in WSL2. Ensure '[boot]\\nsystemd=true' is set in /etc/wsl.conf for native docker-ce."
  fi
fi
