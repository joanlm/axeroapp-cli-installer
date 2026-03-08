# axeroapp CLI Installer

One-command installer for [axeroapp](https://github.com/Axero-Holdings-LLC/axeroapp-cli), the CLI tool for developing Axero Apps.

## Installation

### macOS / Linux

```bash
curl -fsSL https://raw.githubusercontent.com/Axero-Holdings-LLC/axeroapp-cli-installer/main/install.sh | bash
```

### Windows (PowerShell)

```powershell
irm https://raw.githubusercontent.com/Axero-Holdings-LLC/axeroapp-cli-installer/main/install.ps1 | iex
```

### Windows (Git Bash)

```bash
curl -fsSL https://raw.githubusercontent.com/Axero-Holdings-LLC/axeroapp-cli-installer/main/install.sh | bash
```

## What the installer does

1. **Checks for GitHub CLI (`gh`)** - Required for private repo access
   - Offers to install via Homebrew (macOS) or winget (Windows) if missing
   - Provides manual installation instructions if package manager unavailable

2. **Checks GitHub authentication** - Required for private repo access
   - Prints exact `gh auth login` instructions if not authenticated
   - Supports `GITHUB_TOKEN` environment variable for CI/automation

3. **Downloads the latest release** - Platform-appropriate binary
   - Windows: `axeroapp-windows-x64.exe`
   - macOS (Apple Silicon): `axeroapp-darwin-arm64`
   - macOS (Intel): `axeroapp-darwin-x64`
   - Linux (x64): `axeroapp-linux-x64`
   - Linux (ARM64): `axeroapp-linux-arm64`

4. **Installs to PATH**
   - macOS/Linux: `~/.local/bin/axeroapp`
   - Windows: `%LOCALAPPDATA%\axeroapp\axeroapp.exe`

## Prerequisites

- **GitHub CLI** - [Install here](https://cli.github.com)
- **GitHub account** with access to the axeroapp-cli repository

## After Installation

```bash
# Verify installation
axeroapp --version

# Create your first app
axeroapp init my-app

# See all commands
axeroapp --help
```

## Updating

Once installed, update to the latest version:

```bash
axeroapp update
```

## Troubleshooting

### "gh: command not found"

Install GitHub CLI:
- **macOS**: `brew install gh`
- **Windows**: `winget install GitHub.cli`
- **Linux**: See [installation docs](https://cli.github.com/manual/installation)

### "gh is not authenticated"

Run:
```bash
gh auth login
```

Select GitHub.com → HTTPS → Authenticate via browser

### "Download failed"

- Verify you have access to the repository
- Check your GitHub authentication: `gh auth status`
- Try re-authenticating: `gh auth login`
