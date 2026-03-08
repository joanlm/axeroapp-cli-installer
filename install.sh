#!/usr/bin/env bash
#
# axeroapp installer
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/Axero-Holdings-LLC/axeroapp-cli-installer/main/install.sh | bash
#
# Or download and run:
#   bash install.sh
#
set -euo pipefail

# ===== Config =====
REPO="Axero-Holdings-LLC/axeroapp-cli"
INSTALL_DIR="${INSTALL_DIR:-$HOME/.local/bin}"
BINARY_NAME="axeroapp"
# ==================

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

echo ""
echo -e "${CYAN}${BOLD}================================================${NC}"
echo -e "${CYAN}${BOLD}         axeroapp installer                     ${NC}"
echo -e "${CYAN}${BOLD}================================================${NC}"
echo ""

# ===== OS Detection =====

is_windows() {
  case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*) return 0 ;;
    *) return 1 ;;
  esac
}

is_macos() {
  [[ "$(uname -s)" == "Darwin" ]]
}

is_linux() {
  [[ "$(uname -s)" == "Linux" ]]
}

have() { command -v "$1" >/dev/null 2>&1; }

# Detect platform and set asset pattern
detect_platform() {
  local os arch
  os=$(uname -s | tr '[:upper:]' '[:lower:]')
  arch=$(uname -m)

  if is_windows; then
    echo "axeroapp-windows-x64.exe"
  elif is_macos; then
    case "$arch" in
      arm64) echo "axeroapp-darwin-arm64" ;;
      x86_64) echo "axeroapp-darwin-x64" ;;
      *) echo ""; return 1 ;;
    esac
  elif is_linux; then
    case "$arch" in
      x86_64) echo "axeroapp-linux-x64" ;;
      aarch64|arm64) echo "axeroapp-linux-arm64" ;;
      *) echo ""; return 1 ;;
    esac
  else
    echo ""
    return 1
  fi
}

# ===== Dependency: gh CLI =====

install_gh() {
  if have gh; then
    echo -e "${GREEN}[OK]${NC} GitHub CLI (gh) is installed"
    return 0
  fi

  echo -e "${YELLOW}[!]${NC} GitHub CLI (gh) not found"
  echo ""

  if is_windows; then
    if have winget; then
      echo "Would you like to install GitHub CLI via winget? [y/N]"
      read -r response
      if [[ "$response" =~ ^[Yy]$ ]]; then
        echo "Installing gh via winget..."
        winget install --id GitHub.cli -e
        echo ""
        echo -e "${GREEN}[OK]${NC} GitHub CLI installed"
        return 0
      fi
    fi
    echo ""
    echo -e "${BOLD}Please install GitHub CLI manually:${NC}"
    echo ""
    echo -e "  ${CYAN}winget install GitHub.cli${NC}     (if winget available)"
    echo -e "  ${CYAN}https://cli.github.com${NC}        (download installer)"
    echo ""
    echo "Then re-run this script."
    exit 2
  fi

  if is_macos; then
    if have brew; then
      echo "Would you like to install GitHub CLI via Homebrew? [y/N]"
      read -r response
      if [[ "$response" =~ ^[Yy]$ ]]; then
        echo "Installing gh via Homebrew..."
        brew install gh
        echo ""
        echo -e "${GREEN}[OK]${NC} GitHub CLI installed"
        return 0
      fi
    fi
    echo ""
    echo -e "${BOLD}Please install GitHub CLI manually:${NC}"
    echo ""
    echo -e "  ${CYAN}brew install gh${NC}               (if Homebrew available)"
    echo -e "  ${CYAN}https://cli.github.com${NC}        (download installer)"
    echo ""
    echo "Then re-run this script."
    exit 2
  fi

  if is_linux; then
    echo ""
    echo -e "${BOLD}Please install GitHub CLI:${NC}"
    echo ""
    echo -e "  ${CYAN}https://cli.github.com/manual/installation${NC}"
    echo ""
    echo "Common methods:"
    echo -e "  Debian/Ubuntu: ${CYAN}sudo apt install gh${NC}"
    echo -e "  Fedora:        ${CYAN}sudo dnf install gh${NC}"
    echo -e "  Arch:          ${CYAN}sudo pacman -S github-cli${NC}"
    echo ""
    echo "Then re-run this script."
    exit 2
  fi

  echo ""
  echo "Unsupported OS. Please install gh manually:"
  echo "  https://cli.github.com"
  exit 2
}

# ===== Authentication =====

ensure_gh_authed() {
  if gh auth status -h github.com >/dev/null 2>&1; then
    echo -e "${GREEN}[OK]${NC} GitHub CLI is authenticated"
    return 0
  fi

  echo -e "${YELLOW}[!]${NC} GitHub CLI is not authenticated"
  echo ""
  echo -e "${BOLD}Please authenticate with GitHub:${NC}"
  echo ""
  echo -e "  ${CYAN}gh auth login${NC}"
  echo ""
  echo "When prompted:"
  echo "  1. Select: GitHub.com"
  echo "  2. Select: HTTPS"
  echo "  3. Authenticate via browser"
  echo ""
  echo -e "${BOLD}CI/automation alternative:${NC}"
  echo "  Set GITHUB_TOKEN environment variable with repo access"
  echo ""
  echo "Then re-run this script."
  exit 3
}

# ===== Download & Install =====

download_and_install() {
  local asset_name
  asset_name=$(detect_platform)

  if [[ -z "$asset_name" ]]; then
    echo -e "${RED}[ERROR]${NC} Unsupported platform: $(uname -s) $(uname -m)"
    echo ""
    echo "Supported platforms:"
    echo "  - Windows x64"
    echo "  - macOS ARM64 (Apple Silicon)"
    echo "  - macOS x64 (Intel)"
    echo "  - Linux x64"
    echo "  - Linux ARM64"
    exit 4
  fi

  echo -e "Platform: ${GREEN}$(uname -s) $(uname -m)${NC}"
  echo -e "Asset: ${CYAN}$asset_name${NC}"
  echo ""

  # Create install directory
  mkdir -p "$INSTALL_DIR"

  # Create temp directory
  local temp_dir
  temp_dir=$(mktemp -d)
  trap "rm -rf '$temp_dir'" EXIT

  # Download
  echo "Downloading latest release..."
  if ! gh release download -R "$REPO" --pattern "$asset_name" --dir "$temp_dir" 2>/dev/null; then
    echo -e "${RED}[ERROR]${NC} Download failed"
    echo ""
    echo "This could mean:"
    echo "  - No releases available"
    echo "  - No access to the repository"
    echo "  - Asset '$asset_name' not found in release"
    echo ""
    echo "Check: https://github.com/$REPO/releases"
    exit 5
  fi

  # Get version
  local version
  version=$(gh release view -R "$REPO" --json tagName -q '.tagName' 2>/dev/null || echo "unknown")
  echo -e "Version: ${GREEN}$version${NC}"

  # Install
  local src_file="$temp_dir/$asset_name"
  local dest_file="$INSTALL_DIR/$BINARY_NAME"

  if is_windows; then
    dest_file="$INSTALL_DIR/$BINARY_NAME.exe"
  fi

  mv "$src_file" "$dest_file"
  chmod +x "$dest_file"

  echo ""
  echo -e "${GREEN}[OK]${NC} Installed to: $dest_file"
}

# ===== PATH Check =====

check_path() {
  if [[ ":$PATH:" == *":$INSTALL_DIR:"* ]]; then
    return 0
  fi

  echo ""
  echo -e "${YELLOW}Note:${NC} $INSTALL_DIR is not in your PATH"
  echo ""
  echo "Add it to your shell profile:"
  echo ""

  if [[ -n "${ZSH_VERSION:-}" ]] || [[ "$SHELL" == *"zsh"* ]]; then
    echo -e "  ${CYAN}echo 'export PATH=\"\$HOME/.local/bin:\$PATH\"' >> ~/.zshrc${NC}"
    echo -e "  ${CYAN}source ~/.zshrc${NC}"
  else
    echo -e "  ${CYAN}echo 'export PATH=\"\$HOME/.local/bin:\$PATH\"' >> ~/.bashrc${NC}"
    echo -e "  ${CYAN}source ~/.bashrc${NC}"
  fi
}

# ===== Main =====

main() {
  install_gh
  ensure_gh_authed
  echo ""
  download_and_install
  check_path

  echo ""
  echo -e "${GREEN}${BOLD}================================================${NC}"
  echo -e "${GREEN}${BOLD}     Installation complete!                     ${NC}"
  echo -e "${GREEN}${BOLD}================================================${NC}"
  echo ""
  echo "Get started:"
  echo ""
  echo -e "  ${CYAN}axeroapp --version${NC}       Verify installation"
  echo -e "  ${CYAN}axeroapp init my-app${NC}    Create a new app"
  echo -e "  ${CYAN}axeroapp --help${NC}          Show all commands"
  echo ""
}

main "$@"
