# Dotfiles & Portable Workstation Environment

Idempotent, modular workstation bootstrap for **Linux** (Ubuntu/Debian first-class; portable user-space setup on any Linux distro) and **Windows + WSL2**.

## Quick Start

### Linux (Native or inside WSL2)
```bash
git clone https://github.com/jlevigt/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

### Windows Host (for Windows + WSL2)
Run in PowerShell on the Windows host to verify/install WSL2 + Ubuntu, install core host apps via `winget`, and deploy VS Code settings and extensions:
```powershell
powershell -ExecutionPolicy Bypass -File windows\bootstrap.ps1
```
Then open WSL2 Ubuntu and run `./install.sh`.

### Day-to-Day Commands
- **Deploy / re-apply configs** (managed copy with automatic backups):
  ```bash
  bash scripts/deploy-configs.sh
  ```
- **Check config drift without modifying anything:**
  ```bash
  bash scripts/deploy-configs.sh --diff
  ```
- **Run environment health check:**
  ```bash
  bash scripts/doctor.sh
  ```
- **Install optional Cloud & DevOps CLIs** (`oci-cli`, `flyctl`, `cloudamqp`, `neonctl`, `vercel`, `resend-cli`, `wrangler`):
  ```bash
  bash scripts/install-cloud-tools.sh
  ```

---

## Default Software Installation Policy

Every category of software follows a clear default installation method to avoid overlapping managers and keep machines predictable:

| Software Category | Default Method | Examples & Rules |
|---|---|---|
| **OS primitives & core CLI utilities** | **OS package manager** (`apt` first-class; distro pkg manager on other Linux) | `git`, `zsh`, `curl`, `build-essential`, `gh`, `ripgrep`, `fd`, `bat`, `fzf`, `jq`, `htop`, `btop`, `tree`, `httpie`, `openssh-client` |
| **Host-integrated system tools & IDEs** | **Official vendor native repo** | `docker-ce` (native on Linux and inside WSL2 via systemd), VS Code (native Linux); **never Snap** |
| **Language runtimes & package managers** | **`mise`** *(mandatory rule)* | Always use `mise` for language runtimes and package managers. Global `mise.toml` only pins base runtimes (`node = "lts"`, `bun`, `uv`); install project-specific runtimes (`python`, `go`, `java`, `pnpm`, etc.) per-project or on demand via `mise`. |
| **Python CLIs** | **`uv tool`** | Replaces `pipx` (e.g., `uv tool install oci-cli`) |
| **JS / TS CLIs** | **`bun add -g`** | e.g., `vercel`, `wrangler`, `neonctl`, `resend-cli` |
| **Standalone vendor CLIs not in OS repo** | **Official binary / installer** (or `mise` if supported) | e.g., `flyctl`, `cloudamqp`, `lazydocker` |
| **Linux Desktop GUI apps** *(policy standard)* | **Flatpak** by default | Native vendor repo only when host integration is required (VS Code, Docker); **avoid Snap**. (Dotfiles only manages VS Code + settings/extensions.) |
| **Windows host apps & CLIs** | **`winget`** | VS Code, Windows Terminal, Git, PowerShell |

---

## Configuration Management (Managed Copy, No Symlinks)

This repo deploys configuration files into `$HOME` via **managed copies** (`scripts/deploy-configs.sh`), rather than symlinks:
- If a destination file already exists and differs from the repo, the existing file is automatically backed up to `~/.dotfiles-backup/<timestamp>/` before overwriting.
- Use `bash scripts/deploy-configs.sh --diff` anytime to inspect local drift before redeploying.
- Keep machine-specific or private overrides in native local include files that are never overwritten:
  - `~/.zshrc.local` (interactive shell overrides)
  - `~/.zshenv.local` (environment variables / extra PATH entries)
  - `~/.gitconfig.local` (work email, signing keys, machine-specific Git settings)

---

## Directory Structure
- `install.sh`: Main idempotent Linux/WSL2 bootstrap orchestrator.
- `mise.toml`: Base global runtimes (`node`, `bun`, `uv`) deployed to `~/.config/mise/config.toml`.
- `windows/bootstrap.ps1`: Windows host PowerShell + `winget` bootstrap (WSL2 check, core apps, VS Code settings & extensions).
- `scripts/`:
  - `utils.sh`: Shared logging, OS/WSL2/distro detection, and architecture helpers.
  - `install-system.sh`: Debian/Ubuntu APT & Docker/VS Code repo setup; prints package checklist on non-Debian distros.
  - `install-ohmyzsh.sh` & `install-plugins.sh`: Oh My Zsh and plugins (`zsh-autosuggestions`, `zsh-syntax-highlighting`, `zoxide`).
  - `deploy-configs.sh`: Managed copy config deployer with automatic backups and `--diff` mode.
  - `install-vscode-extensions.sh`: VS Code extension installer (auto-skipped on WSL2).
  - `install-cloud-tools.sh`: Opt-in installer for auth-requiring Cloud & DevOps CLIs.
  - `doctor.sh`: Environment and config-drift health check.
- `zsh/`, `git/`, `vscode/`, `xdg/`: Tracked source configuration files.
