#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

source "$SCRIPT_DIR/utils.sh"

MODE="deploy"
if [ "${1:-}" = "--diff" ]; then
  MODE="diff"
elif [ -n "${1:-}" ]; then
  log_error "Unknown argument: $1"
  echo "Usage: bash scripts/deploy-configs.sh [--diff]"
  exit 1
fi

BACKUP_ROOT="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
BACKUPS_CREATED=0
DRIFT_FOUND=0

deploy_file() {
  local rel_src="$1"
  local dest="$2"
  local file_mode="${3:-0644}"
  local src="$DOTFILES_DIR/$rel_src"

  if [ ! -f "$src" ]; then
    log_warn "Source file missing: $src"
    return 0
  fi

  if [ "$MODE" = "diff" ]; then
    if [ -L "$dest" ]; then
      log_warn "SYMLINK (legacy): $dest -> $(readlink -f "$dest" 2>/dev/null || true)"
      DRIFT_FOUND=1
    elif [ ! -e "$dest" ]; then
      log_warn "MISSING: $dest (from $rel_src)"
      DRIFT_FOUND=1
    elif ! cmp -s "$src" "$dest"; then
      log_warn "MODIFIED: $dest differs from $rel_src"
      diff -u "$dest" "$src" || true
      DRIFT_FOUND=1
    else
      log_success "IN SYNC: $dest"
    fi
    return 0
  fi

  mkdir -p "$(dirname "$dest")"

  # Handle legacy symlinks cleanly without modifying the target file
  if [ -L "$dest" ]; then
    local link_target
    link_target="$(readlink -f "$dest" 2>/dev/null || true)"
    if [ "$link_target" != "$src" ] && [ -f "$dest" ]; then
      local backup_path="$BACKUP_ROOT/${dest#"$HOME"/}"
      mkdir -p "$(dirname "$backup_path")"
      cp -L "$dest" "$backup_path"
      BACKUPS_CREATED=$((BACKUPS_CREATED + 1))
      log_info "Backed up external symlink target: $dest -> $backup_path"
    fi
    rm -f "$dest"
  elif [ -e "$dest" ]; then
    if cmp -s "$src" "$dest"; then
      chmod "$file_mode" "$dest"
      log_info "Unchanged: $dest"
      return 0
    fi
    local backup_path="$BACKUP_ROOT/${dest#"$HOME"/}"
    mkdir -p "$(dirname "$backup_path")"
    cp -a "$dest" "$backup_path"
    BACKUPS_CREATED=$((BACKUPS_CREATED + 1))
    log_warn "Backed up existing file: $dest -> $backup_path"
  fi

  install -m "$file_mode" "$src" "$dest"
  log_success "Deployed: $dest"
}

# Remove legacy ~/.env symlink if present (avoids dotenv collisions in $HOME)
if [ "$MODE" = "deploy" ] && [ -L "$HOME/.env" ]; then
  rm -f "$HOME/.env"
  log_info "Removed legacy ~/.env symlink."
fi

# Core user configs (all Linux & WSL2 environments)
deploy_file "zsh/.zshenv" "$HOME/.zshenv" 0644
deploy_file "zsh/.zshrc" "$HOME/.zshrc" 0644
deploy_file "zsh/aliases.zsh" "$HOME/.aliases" 0644
deploy_file "zsh/functions.zsh" "$HOME/.functions" 0644
deploy_file "git/.gitconfig" "$HOME/.gitconfig" 0644
deploy_file "mise.toml" "$HOME/.config/mise/config.toml" 0644

# Native Linux desktop configs (skipped on WSL2 where VS Code & desktop live on Windows host)
if is_wsl; then
  log_info "WSL2 detected: skipping Linux desktop configs (VS Code settings & XDG user-dirs)."
else
  deploy_file "xdg/user-dirs.dirs" "$HOME/.config/user-dirs.dirs" 0644
  deploy_file "vscode/settings.json" "$HOME/.config/Code/User/settings.json" 0644
fi

if [ "$MODE" = "diff" ]; then
  if [ "$DRIFT_FOUND" -eq 0 ]; then
    log_success "All managed configuration files are in sync."
  else
    log_warn "Drift detected. Run 'bash scripts/deploy-configs.sh' to deploy repo versions (backups are automatic)."
    exit 1
  fi
else
  if [ "$BACKUPS_CREATED" -gt 0 ]; then
    log_info "Backups saved to: $BACKUP_ROOT"
  fi
  log_success "Configuration deployment complete."
fi
