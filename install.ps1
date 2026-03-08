#
# axeroapp installer for Windows
#
# Usage (PowerShell):
#   irm https://raw.githubusercontent.com/Axero-Holdings-LLC/axeroapp-cli-installer/main/install.ps1 | iex
#
# Or download and run:
#   .\install.ps1
#

function Install-Axeroapp {
    $ErrorActionPreference = "Stop"

    # ===== Config =====
    $GithubRepo = "Axero-Holdings-LLC/axeroapp-cli"
    $InstallDir = "$env:LOCALAPPDATA\axeroapp"
    $BinaryName = "axeroapp-windows-x64.exe"
    # ==================

    Write-Host ""
    Write-Host "================================================" -ForegroundColor Cyan
    Write-Host "         axeroapp installer                     " -ForegroundColor Cyan
    Write-Host "================================================" -ForegroundColor Cyan
    Write-Host ""

    # ===== Architecture Check =====

    if (-not [System.Environment]::Is64BitOperatingSystem) {
        Write-Host "[ERROR] 32-bit Windows is not supported" -ForegroundColor Red
        return
    }

    Write-Host "Platform: Windows x64" -ForegroundColor Green
    Write-Host ""

    # ===== Dependency: gh CLI =====

    $ghInstalled = $false
    try {
        $null = Get-Command gh -ErrorAction Stop
        $ghInstalled = $true
        Write-Host "[OK] GitHub CLI (gh) is installed" -ForegroundColor Green
    } catch {
        Write-Host "[!] GitHub CLI (gh) not found" -ForegroundColor Yellow
        Write-Host ""

        # Check if winget is available
        $wingetAvailable = $false
        try {
            $null = Get-Command winget -ErrorAction Stop
            $wingetAvailable = $true
        } catch {}

        if ($wingetAvailable) {
            $response = Read-Host "Would you like to install GitHub CLI via winget? [y/N]"
            if ($response -match '^[Yy]$') {
                Write-Host "Installing gh via winget..." -ForegroundColor Cyan
                winget install --id GitHub.cli -e --accept-source-agreements --accept-package-agreements
                Write-Host ""
                Write-Host "[OK] GitHub CLI installed" -ForegroundColor Green
                Write-Host ""
                Write-Host "Please restart PowerShell and run this script again." -ForegroundColor Yellow
                return
            }
        }

        Write-Host ""
        Write-Host "Please install GitHub CLI manually:" -ForegroundColor White
        Write-Host ""
        Write-Host "  winget install GitHub.cli" -ForegroundColor Cyan -NoNewline
        Write-Host "     (if winget available)"
        Write-Host "  https://cli.github.com" -ForegroundColor Cyan -NoNewline
        Write-Host "        (download installer)"
        Write-Host ""
        Write-Host "Then re-run this script."
        return
    }

    # ===== Authentication Check =====

    $ghAuthed = $false
    try {
        $authStatus = gh auth status -h github.com 2>&1
        if ($LASTEXITCODE -eq 0) {
            $ghAuthed = $true
            Write-Host "[OK] GitHub CLI is authenticated" -ForegroundColor Green
        }
    } catch {}

    if (-not $ghAuthed) {
        Write-Host "[!] GitHub CLI is not authenticated" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "Please authenticate with GitHub:" -ForegroundColor White
        Write-Host ""
        Write-Host "  gh auth login" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "When prompted:"
        Write-Host "  1. Select: GitHub.com"
        Write-Host "  2. Select: HTTPS"
        Write-Host "  3. Authenticate via browser"
        Write-Host ""
        Write-Host "CI/automation alternative:" -ForegroundColor White
        Write-Host "  Set GITHUB_TOKEN environment variable with repo access"
        Write-Host ""
        Write-Host "Then re-run this script."
        return
    }

    Write-Host ""

    # ===== Download & Install =====

    # Create install directory
    if (-not (Test-Path $InstallDir)) {
        New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    }

    # Create temp directory
    $TempDir = Join-Path $env:TEMP "axeroapp-install-$(Get-Random)"
    New-Item -ItemType Directory -Path $TempDir -Force | Out-Null

    Write-Host "Downloading latest release..." -ForegroundColor Cyan

    try {
        Push-Location $TempDir
        $downloadOutput = gh release download -R $GithubRepo --pattern $BinaryName 2>&1
        if ($LASTEXITCODE -ne 0) {
            throw "Download failed"
        }
        Pop-Location
    } catch {
        Pop-Location
        Write-Host "[ERROR] Download failed" -ForegroundColor Red
        Write-Host ""
        Write-Host "This could mean:"
        Write-Host "  - No releases available"
        Write-Host "  - No access to the repository"
        Write-Host "  - Asset '$BinaryName' not found in release"
        Write-Host ""
        Write-Host "Check: https://github.com/$GithubRepo/releases"
        Remove-Item $TempDir -Recurse -Force -ErrorAction SilentlyContinue
        return
    }

    # Get version
    $Version = "unknown"
    try {
        $Version = gh release view -R $GithubRepo --json tagName -q '.tagName' 2>$null
    } catch {}

    Write-Host "Version: $Version" -ForegroundColor Green

    # Install
    $SrcFile = Join-Path $TempDir $BinaryName
    $DestFile = Join-Path $InstallDir "axeroapp.exe"

    if (-not (Test-Path $SrcFile)) {
        Write-Host "[ERROR] Downloaded file not found" -ForegroundColor Red
        Remove-Item $TempDir -Recurse -Force -ErrorAction SilentlyContinue
        return
    }

    try {
        if (Test-Path $DestFile) {
            Remove-Item $DestFile -Force
        }
        Move-Item $SrcFile $DestFile -Force
    } catch {
        Write-Host "[ERROR] Could not install. Binary may be in use." -ForegroundColor Red
        Write-Host "Close any running axeroapp and try again." -ForegroundColor Yellow
        Remove-Item $TempDir -Recurse -Force -ErrorAction SilentlyContinue
        return
    }

    # Cleanup
    Remove-Item $TempDir -Recurse -Force -ErrorAction SilentlyContinue

    Write-Host ""
    Write-Host "[OK] Installed to: $DestFile" -ForegroundColor Green

    # ===== PATH Check =====

    $UserPath = [Environment]::GetEnvironmentVariable("Path", [EnvironmentVariableTarget]::User)
    if ($UserPath -notlike "*$InstallDir*") {
        Write-Host ""
        Write-Host "Adding to PATH..." -ForegroundColor Cyan
        $NewPath = "$UserPath;$InstallDir"
        [Environment]::SetEnvironmentVariable("Path", $NewPath, [EnvironmentVariableTarget]::User)
        Write-Host "[OK] Added $InstallDir to user PATH" -ForegroundColor Green
        Write-Host ""
        Write-Host "Note: Restart your terminal for PATH changes to take effect" -ForegroundColor Yellow
    }

    Write-Host ""
    Write-Host "================================================" -ForegroundColor Green
    Write-Host "     Installation complete!                     " -ForegroundColor Green
    Write-Host "================================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "Get started (after restarting terminal):" -ForegroundColor White
    Write-Host ""
    Write-Host "  axeroapp --version" -ForegroundColor Cyan -NoNewline
    Write-Host "       Verify installation"
    Write-Host "  axeroapp init my-app" -ForegroundColor Cyan -NoNewline
    Write-Host "    Create a new app"
    Write-Host "  axeroapp --help" -ForegroundColor Cyan -NoNewline
    Write-Host "          Show all commands"
    Write-Host ""
}

# Run the installer
Install-Axeroapp
