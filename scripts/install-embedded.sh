#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/utils.sh"

log_info "Configuring embedded development environment..."

# 1. PlatformIO via pipx
if command -v pipx >/dev/null 2>&1; then
  if pipx list | grep -q "package platformio"; then
    log_info "PlatformIO is already installed via pipx."
  else
    log_info "Installing PlatformIO via pipx..."
    pipx install platformio
    pipx ensurepath || true
    log_success "PlatformIO installed successfully."
  fi
else
  log_error "pipx is not installed. Please run install-apt.sh first."
fi

# 2. Add user to serial / hardware groups (dialout, plugdev)
for grp in dialout plugdev; do
  if getent group "$grp" >/dev/null 2>&1; then
    if ! id -nG "$USER" | grep -qw "$grp"; then
      log_info "Adding $USER to $grp group for hardware/serial access..."
      sudo usermod -aG "$grp" "$USER" || true
    fi
  fi
done

# 3. PlatformIO Udev Rules (allows access to boards without sudo)
UDEV_RULE="/etc/udev/rules.d/99-platformio-udev.rules"
if [ ! -f "$UDEV_RULE" ]; then
  log_info "Installing PlatformIO udev rules..."
  if command -v curl >/dev/null 2>&1; then
    sudo curl -fsSL https://raw.githubusercontent.com/platformio/platformio-core/develop/platformio/assets/system/99-platformio-udev.rules -o "$UDEV_RULE" || true
    if [ -f "$UDEV_RULE" ]; then
      sudo udevadm control --reload-rules || true
      sudo udevadm trigger || true
      log_success "Udev rules installed."
    fi
  fi
else
  log_info "PlatformIO udev rules already present."
fi

log_success "Embedded environment configured."
