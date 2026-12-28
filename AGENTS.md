# Dotfiles & Portable Workstation Environment

Idempotent, modular workstation bootstrap for **Linux** (Ubuntu/Debian first-class; user-space portable on any Linux distro) and **Windows + WSL2**.

## Software Installation Standards (Mandatory Rules)
1. **Use `mise` for all language runtimes and package managers.** Global `mise.toml` only includes base runtimes (`node = "lts"`, `bun`, `uv`); install other runtimes (`python`, `go`, `java`, `pnpm`, etc.) per-project or on demand via `mise`.
2. **OS package manager (`apt` first-class)** for OS primitives and core CLI utilities (`git`, `zsh`, `curl`, `build-essential`, `gh`, `ripgrep`, `fd`, `bat`, `fzf`, `jq`, `btop`, `tree`, `httpie`, etc.).
3. **Official vendor native repos** for host-integrated system tools/IDEs (`docker-ce`, native Linux VS Code). Never use Snap.
4. **`uv tool`** for Python CLIs (do not use `pipx`).
5. **`bun add -g`** for global JS/TS CLIs.
6. **Official binary / installer** (or `mise` if supported) for standalone vendor CLIs not in OS repos (`flyctl`, `cloudamqp`, etc.).
7. **Flatpak by default** for Linux desktop GUI apps (policy standard; dotfiles only manages VS Code + settings/extensions).
8. **`winget`** for Windows host apps & CLIs (`windows/bootstrap.ps1`).

## Directory Structure
- `install.sh`: Main idempotent Linux/WSL2 bootstrap orchestrator.
- `mise.toml`: Base global runtimes (`node`, `bun`, `uv`) deployed to `~/.config/mise/config.toml`.
- `windows/bootstrap.ps1`: Windows host PowerShell + `winget` bootstrap for WSL2 + core apps + VS Code settings/extensions.
- `scripts/`: Modular Bash scripts (`utils.sh`, `install-system.sh`, `install-ohmyzsh.sh`, `install-plugins.sh`, `deploy-configs.sh`, `install-vscode-extensions.sh`, `install-cloud-tools.sh`, `doctor.sh`).
- `zsh/`, `git/`, `vscode/`, `xdg/`: Source configuration files deployed to `$HOME` via managed copies (no symlinks).

## Commands
- Full Linux/WSL2 bootstrap: `./install.sh` (uses `sudo` on Debian/Ubuntu for APT & Docker)
- Windows host bootstrap: `powershell -ExecutionPolicy Bypass -File windows\bootstrap.ps1`
- Deploy configs (managed copy + backup): `bash scripts/deploy-configs.sh`
- Inspect config drift: `bash scripts/deploy-configs.sh --diff`
- Optional cloud/DevOps CLIs: `bash scripts/install-cloud-tools.sh`
- Environment health check: `bash scripts/doctor.sh`

## Development Conventions
1. **Idempotency:** Every script must be safe to re-run without side effects or duplicate lines.
2. **Modularity:** Keep installation logic inside `scripts/` grouped by concern.
3. **Managed Copy Over Symlinks:** Deploy configs via `scripts/deploy-configs.sh` with timestamped backups (`~/.dotfiles-backup/<timestamp>`), and support machine-local overrides (`~/.zshrc.local`, `~/.zshenv.local`, `~/.gitconfig.local`). Never store secrets, tokens, or API keys in tracked files.
4. **Environment Awareness:** Auto-detect WSL2 (`is_wsl`) and Debian/Ubuntu (`is_debian_family`) via `scripts/utils.sh` so Linux desktop-only steps are skipped on WSL2 and non-Debian Linux distros degrade gracefully.
