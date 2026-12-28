<#
.SYNOPSIS
    Idempotent Windows host bootstrap for WSL2 + core desktop developer tools.
.DESCRIPTION
    - Verifies/bootstraps WSL2 + Ubuntu
    - Installs core Windows host apps via winget (VS Code, Windows Terminal, Git, PowerShell)
    - Deploys vscode/settings.json via managed copy with automatic timestamped backups
    - Installs VS Code extensions from vscode/extensions.txt (including Remote-WSL)
.PARAMETER SkipWsl
    Skip WSL2 / Ubuntu verification and installation.
.PARAMETER SkipApps
    Skip winget package installation.
.PARAMETER DiffOnly
    Compare tracked VS Code settings against the installed file without modifying anything.
#>
[CmdletBinding()]
param(
    [switch]$SkipWsl,
    [switch]$SkipApps,
    [switch]$DiffOnly
)

$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$DotfilesDir = Split-Path -Parent $ScriptDir
$Timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$BackupRoot = Join-Path $env:USERPROFILE ".dotfiles-backup\$Timestamp"

function Write-Info($Message)    { Write-Host "[INFO] $Message" -ForegroundColor Cyan }
function Write-Success($Message) { Write-Host "[SUCCESS] $Message" -ForegroundColor Green }
function Write-Warn($Message)    { Write-Host "[WARN] $Message" -ForegroundColor Yellow }
function Write-Err($Message)     { Write-Host "[ERROR] $Message" -ForegroundColor Red }

function Copy-ManagedFile {
    param(
        [Parameter(Mandatory = $true)][string]$Source,
        [Parameter(Mandatory = $true)][string]$Destination
    )

    if (-not (Test-Path -LiteralPath $Source)) {
        Write-Warn "Source file missing: $Source"
        return
    }

    $destExists = Test-Path -LiteralPath $Destination
    if ($DiffOnly) {
        if (-not $destExists) {
            Write-Warn "MISSING: $Destination"
            return
        }
        $srcHash = (Get-FileHash -LiteralPath $Source -Algorithm SHA256).Hash
        $dstHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
        if ($srcHash -eq $dstHash) {
            Write-Success "IN SYNC: $Destination"
        } else {
            Write-Warn "MODIFIED: $Destination differs from $Source"
        }
        return
    }

    $destDir = Split-Path -Parent $Destination
    if (-not (Test-Path -LiteralPath $destDir)) {
        New-Item -ItemType Directory -Path $destDir -Force | Out-Null
    }

    if ($destExists) {
        $srcHash = (Get-FileHash -LiteralPath $Source -Algorithm SHA256).Hash
        $dstHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
        if ($srcHash -eq $dstHash) {
            Write-Info "Unchanged: $Destination"
            return
        }

        $relName = Split-Path -Leaf $Destination
        if (-not (Test-Path -LiteralPath $BackupRoot)) {
            New-Item -ItemType Directory -Path $BackupRoot -Force | Out-Null
        }
        $backupPath = Join-Path $BackupRoot $relName
        Copy-Item -LiteralPath $Destination -Destination $backupPath -Force
        Write-Warn "Backed up existing file: $Destination -> $backupPath"
    }

    Copy-Item -LiteralPath $Source -Destination $Destination -Force
    Write-Success "Deployed: $Destination"
}

if ($DiffOnly) {
    $vsCodeSrc = Join-Path $DotfilesDir "vscode\settings.json"
    $vsCodeDst = Join-Path $env:APPDATA "Code\User\settings.json"
    Copy-ManagedFile -Source $vsCodeSrc -Destination $vsCodeDst
    exit 0
}

# 1. Verify / Bootstrap WSL2 + Ubuntu
if (-not $SkipWsl) {
    Write-Info "[1/4] Checking WSL2 & Ubuntu installation..."
    if (Get-Command wsl -ErrorAction SilentlyContinue) {
        $env:WSL_UTF8 = "1"
        $distros = (& wsl --list --quiet 2>$null | ForEach-Object { ($_ -replace "`0", "").Trim() } | Where-Object { $_ -ne "" })
        if ($distros -and ($distros | Where-Object { $_ -match "^Ubuntu" })) {
            Write-Success "WSL2 Ubuntu distribution detected."
        } else {
            Write-Warn "No Ubuntu WSL2 distribution detected. Running 'wsl --install -d Ubuntu'..."
            Write-Info "Note: Enabling WSL2 for the first time requires Administrator privileges and a reboot."
            & wsl --install -d Ubuntu
        }
    } else {
        Write-Warn "'wsl' command not found. Enable WSL2 via an elevated PowerShell: wsl --install -d Ubuntu"
    }
}

# 2. Install Core Windows Host Apps via winget
if (-not $SkipApps) {
    Write-Info "[2/4] Installing core Windows host apps via winget..."
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Err "winget is not available. Install 'App Installer' from the Microsoft Store first."
        exit 1
    }

    $WingetPackages = @(
        "Microsoft.VisualStudioCode",
        "Microsoft.WindowsTerminal",
        "Git.Git",
        "Microsoft.PowerShell"
    )

    foreach ($pkg in $WingetPackages) {
        $installed = & winget list --id $pkg --exact --accept-source-agreements 2>$null | Select-String -SimpleMatch $pkg
        if ($installed) {
            Write-Info "Already installed: $pkg"
        } else {
            Write-Info "Installing via winget: $pkg"
            & winget install --id $pkg --exact --silent --accept-package-agreements --accept-source-agreements
        }
    }
    Write-Success "Core winget apps verified."
}

# 3. Deploy VS Code settings.json (managed copy + backup)
Write-Info "[3/4] Deploying VS Code settings.json..."
$vsCodeSrc = Join-Path $DotfilesDir "vscode\settings.json"
$vsCodeDst = Join-Path $env:APPDATA "Code\User\settings.json"
Copy-ManagedFile -Source $vsCodeSrc -Destination $vsCodeDst

# 4. Install VS Code extensions
Write-Info "[4/4] Verifying VS Code extensions..."
$codeCmd = Get-Command code -ErrorAction SilentlyContinue
if (-not $codeCmd) {
    $fallbackCode = Join-Path $env:LOCALAPPDATA "Programs\Microsoft VS Code\bin\code.cmd"
    if (Test-Path -LiteralPath $fallbackCode) {
        $codeCmd = $fallbackCode
    }
}

$extensionsFile = Join-Path $DotfilesDir "vscode\extensions.txt"
if ($codeCmd -and (Test-Path -LiteralPath $extensionsFile)) {
    $installedExts = (& $codeCmd --list-extensions 2>$null) -join "`n"
    Get-Content -LiteralPath $extensionsFile | ForEach-Object {
        $ext = $_.Trim()
        if ($ext -and -not $ext.StartsWith("#")) {
            if ($installedExts -match "(?im)^$([regex]::Escape($ext))$") {
                Write-Info "Extension already installed: $ext"
            } else {
                Write-Info "Installing extension: $ext"
                & $codeCmd --install-extension $ext --force | Out-Null
            }
        }
    }
    Write-Success "VS Code extensions verified."
} else {
    Write-Warn "VS Code CLI ('code') not found in PATH yet. Re-open PowerShell and re-run to install extensions."
}

Write-Success "Windows host bootstrap complete!"
Write-Info "Next: Inside WSL2 Ubuntu, clone this repo and run './install.sh'."
