#!/usr/bin/env bash
# =============================================================================
#  Automated Cybersecurity Toolbox Installer
#  Targets: Debian / Ubuntu / Kali
#  Version: Professional Edition (Optimized and updated)
#  Author - Ashish (ashiii27)
# =============================================================================

set -Eeuo pipefail

# =============================================================================
# GLOBALS
# =============================================================================

LOGFILE="/var/log/cybertoolbox-install.log"
INSTALL_DIR="/opt/cybertoolbox"
TOOLS_DIR="${INSTALL_DIR}/tools"
WORDLIST_DIR="${INSTALL_DIR}/wordlists"
PYTHON_ENV="/opt/pentest-venv"

export DEBIAN_FRONTEND=noninteractive

# =============================================================================
# LOGGING
# =============================================================================

mkdir -p "$(dirname "$LOGFILE")"
touch "$LOGFILE"

exec > >(tee -a "$LOGFILE") 2>&1

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

info()  { echo -e "${GREEN}[+]${NC} $*"; }
warn()  { echo -e "${YELLOW}[!]${NC} $*"; }
err()   { echo -e "${RED}[-]${NC} $*"; }

trap 'err "Installation failed at line $LINENO. Check $LOGFILE for details."' ERR

# =============================================================================
# ROOT CHECK
# =============================================================================

if [[ $EUID -ne 0 ]]; then
    err "Run this script as root or with sudo."
    exit 1
fi

# =============================================================================
# OS CHECK
# =============================================================================

if ! grep -qiE 'debian|ubuntu|kali' /etc/os-release; then
    warn "Unsupported OS detected. Continuing anyway..."
fi

ARCH=$(dpkg --print-architecture)
info "Detected architecture: $ARCH"

# =============================================================================
# FLAGS
# =============================================================================

INSTALL_MODE="full"

for arg in "$@"; do
    case "$arg" in
        --minimal)    INSTALL_MODE="minimal" ;;
        --full)       INSTALL_MODE="full" ;;
        --recon-only) INSTALL_MODE="recon" ;;
        --web-only)   INSTALL_MODE="web" ;;
    esac
done

info "Installation mode: $INSTALL_MODE"

# =============================================================================
# MODE HELPERS
# =============================================================================

# Returns 0 (true) if the current mode should include the given category.
# Usage: should_install recon && { ... }
should_install() {
    local category="$1"
    case "$INSTALL_MODE" in
        full)    return 0 ;;
        minimal) [[ "$category" == "base" ]] && return 0 || return 1 ;;
        recon)   [[ "$category" == "base" || "$category" == "recon" ]] && return 0 || return 1 ;;
        web)     [[ "$category" == "base" || "$category" == "web" ]] && return 0 || return 1 ;;
    esac
    return 1
}

# =============================================================================
# DIRECTORIES
# =============================================================================

mkdir -p \
    "$TOOLS_DIR" \
    "$WORDLIST_DIR"

if [[ -n "${SUDO_USER:-}" ]]; then
    USER_HOME=$(getent passwd "$SUDO_USER" | cut -d: -f6)
else
    USER_HOME="$HOME"
fi

for dir in tools labs loot reports screenshots notes targets; do
    mkdir -p "${USER_HOME}/${dir}"
done

if [[ -n "${SUDO_USER:-}" ]]; then
    chown -R "$SUDO_USER:$SUDO_USER" \
        "${USER_HOME}/tools" \
        "${USER_HOME}/labs" \
        "${USER_HOME}/loot" \
        "${USER_HOME}/reports" \
        "${USER_HOME}/screenshots" \
        "${USER_HOME}/notes" \
        "${USER_HOME}/targets"
fi

# =============================================================================
# HELPER FUNCTIONS
# =============================================================================

install_apt_tool() {
    local pkg="$1"

    if dpkg -s "$pkg" &>/dev/null; then
        info "$pkg already installed."
        return
    fi

    info "Installing apt package: $pkg"

    if apt install -y "$pkg"; then
        info "$pkg installed successfully."
    else
        warn "Failed to install $pkg"
    fi
}

verify_tool() {
    local tool="$1"

    if command -v "$tool" &>/dev/null; then
        info "$tool verified."
    else
        warn "$tool not found in PATH."
    fi
}

append_if_missing() {
    local line="$1"
    local file="$2"

    grep -qxF "$line" "$file" 2>/dev/null || echo "$line" >> "$file"
}

checkpoint() {
    touch "/tmp/cybertoolbox_$1.done"
}

is_done() {
    [[ -f "/tmp/cybertoolbox_$1.done" ]]
}

# Verify a downloaded file against a known SHA256 checksum before executing it.
verify_checksum() {
    local file="$1"
    local expected="$2"
    local actual

    actual=$(sha256sum "$file" | awk '{print $1}')

    if [[ "$actual" != "$expected" ]]; then
        err "Checksum mismatch for $file"
        err "  expected: $expected"
        err "  got:      $actual"
        return 1
    fi

    info "Checksum verified: $file"
}

# Install a Go tool only if it is not already in PATH.
install_go_tool() {
    local pkg="$1"
    local bin_name

    bin_name=$(basename "${pkg%%@*}" | awk -F'/' '{print $NF}')

    if command -v "$bin_name" &>/dev/null; then
        info "Go tool already installed: $bin_name"
        return
    fi

    info "Installing Go tool: $pkg"

    if go install -v "$pkg"; then
        info "Installed: $pkg"
    else
        warn "Failed: $pkg"
    fi
}

# =============================================================================
# SYSTEM UPDATE
# =============================================================================

if ! is_done "system_update"; then
    info "Updating system..."

    apt update -y
    apt upgrade -y

    checkpoint "system_update"
fi

# =============================================================================
# BASE DEPENDENCIES
# =============================================================================

BASE_PACKAGES=(
    curl
    wget
    git
    unzip
    zip
    tar
    jq
    vim
    nano
    tmux
    zsh
    build-essential
    software-properties-common
    apt-transport-https
    ca-certificates
    gnupg
    lsb-release
    net-tools
    dnsutils
    whois
    python3
    python3-pip
    python3-venv
    python3-dev
    ruby
    ruby-dev
    docker.io
    docker-compose
)

if ! is_done "base_packages"; then
    info "Installing base packages..."

    for pkg in "${BASE_PACKAGES[@]}"; do
        install_apt_tool "$pkg"
    done

    checkpoint "base_packages"
fi

# =============================================================================
# DOCKER SETUP
# =============================================================================

if ! is_done "docker"; then
    info "Configuring Docker..."

    systemctl enable docker --now

    if [[ -n "${SUDO_USER:-}" ]]; then
        usermod -aG docker "$SUDO_USER"
    fi

    checkpoint "docker"
fi

# =============================================================================
# GO INSTALLATION
# =============================================================================

GO_VERSION="1.22.4"

# SHA256 checksums from https://go.dev/dl/
declare -A GO_CHECKSUMS=(
    [amd64]="ba79d4526102575196273416239cca418a651e049c2b099f3159db85e7bade7d"
    [arm64]="8efb9b516e66e8bd0da000c6d2e27a491e4f6c2a01f4e5d7db0b14c5d7fe20de"
)

if ! command -v go &>/dev/null || [[ "$(go version 2>/dev/null | awk '{print $3}' | tr -d 'go')" != "$GO_VERSION" ]]; then
    info "Installing Go $GO_VERSION..."

    GO_TARBALL="go${GO_VERSION}.linux-${ARCH}.tar.gz"
    GO_URL="https://go.dev/dl/${GO_TARBALL}"
    GO_TMP="/tmp/${GO_TARBALL}"

    wget "$GO_URL" -O "$GO_TMP"

    if [[ -n "${GO_CHECKSUMS[$ARCH]:-}" ]]; then
        verify_checksum "$GO_TMP" "${GO_CHECKSUMS[$ARCH]}"
    else
        warn "No checksum available for architecture $ARCH, skipping verification."
    fi

    rm -rf /usr/local/go
    tar -C /usr/local -xzf "$GO_TMP"
    rm -f "$GO_TMP"

    info "Go $GO_VERSION installed."
fi

export PATH="$PATH:/usr/local/go/bin"
export GOPATH="${HOME}/go"
export PATH="$PATH:${GOPATH}/bin"

mkdir -p "${GOPATH}/bin"

GO_PROFILE="/etc/profile.d/go.sh"
append_if_missing 'export PATH=$PATH:/usr/local/go/bin' "$GO_PROFILE"
append_if_missing 'export GOPATH=$HOME/go' "$GO_PROFILE"
append_if_missing 'export PATH=$PATH:$GOPATH/bin' "$GO_PROFILE"

append_if_missing 'export PATH=$PATH:$HOME/go/bin' "${USER_HOME}/.bashrc"
append_if_missing 'export PATH=$PATH:$HOME/go/bin' "${USER_HOME}/.zshrc"

# =============================================================================
# CORE APT TOOLS (recon + web + exploitation)
# =============================================================================

RECON_TOOLS=(
    nmap
    masscan
    enum4linux
    smbclient
    dnsutils
    whois
    whatweb
)

WEB_TOOLS=(
    sqlmap
    gobuster
    feroxbuster
    wpscan
    wireshark
)

EXPLOIT_TOOLS=(
    hashcat
    john
    responder
    exploitdb
    aircrack-ng
    bettercap
    adb
)

if ! is_done "core_tools"; then
    info "Installing core security tools..."

    if should_install recon; then
        for pkg in "${RECON_TOOLS[@]}"; do
            install_apt_tool "$pkg"
        done
    fi

    if should_install web; then
        for pkg in "${WEB_TOOLS[@]}"; do
            install_apt_tool "$pkg"
        done
    fi

    if should_install full; then
        for pkg in "${EXPLOIT_TOOLS[@]}"; do
            install_apt_tool "$pkg"
        done
    fi

    checkpoint "core_tools"
fi

# =============================================================================
# GO-BASED TOOLS
# =============================================================================

if ! is_done "go_tools"; then

    if should_install recon; then
        install_go_tool github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest
        install_go_tool github.com/projectdiscovery/httpx/cmd/httpx@latest
        install_go_tool github.com/projectdiscovery/naabu/v2/cmd/naabu@latest
        install_go_tool github.com/projectdiscovery/dnsx/cmd/dnsx@latest
        install_go_tool github.com/projectdiscovery/katana/cmd/katana@latest
        install_go_tool github.com/projectdiscovery/uncover/cmd/uncover@latest
        install_go_tool github.com/projectdiscovery/chaos-client/cmd/chaos@latest
        install_go_tool github.com/lc/gau/v2/cmd/gau@latest
        install_go_tool github.com/tomnomnom/waybackurls@latest
        install_go_tool github.com/tomnomnom/assetfinder@latest
        install_go_tool github.com/tomnomnom/gf@latest
        install_go_tool github.com/tomnomnom/qsreplace@latest
    fi

    if should_install web; then
        install_go_tool github.com/projectdiscovery/nuclei/v3/cmd/nuclei@latest
        install_go_tool github.com/ffuf/ffuf/v2@latest
        install_go_tool github.com/OJ/gobuster/v3@latest
        install_go_tool github.com/hahwul/dalfox/v2@latest
    fi

    if should_install full; then
        install_go_tool github.com/jpillora/chisel@latest
        install_go_tool github.com/ropnop/kerbrute@latest
    fi

    checkpoint "go_tools"
fi

# =============================================================================
# PYTHON VIRTUAL ENVIRONMENT
# =============================================================================

if ! is_done "python_env"; then
    info "Creating Python virtual environment at $PYTHON_ENV..."

    python3 -m venv "$PYTHON_ENV"

    PIP="${PYTHON_ENV}/bin/pip"
    PYTHON="${PYTHON_ENV}/bin/python"

    "$PIP" install --upgrade pip setuptools wheel

    BASE_PY_PKGS=(
        impacket
        pycryptodome
        mitmproxy
    )

    RECON_PY_PKGS=(
        theHarvester
        recon-ng
    )

    WEB_PY_PKGS=(
        dirsearch
        wfuzz
    )

    FULL_PY_PKGS=(
        frida-tools
        mitm6
        bloodhound
    )

    for pkg in "${BASE_PY_PKGS[@]}"; do
        "$PIP" install "$pkg" || warn "pip: failed to install $pkg"
    done

    if should_install recon; then
        for pkg in "${RECON_PY_PKGS[@]}"; do
            "$PIP" install "$pkg" || warn "pip: failed to install $pkg"
        done
    fi

    if should_install web; then
        for pkg in "${WEB_PY_PKGS[@]}"; do
            "$PIP" install "$pkg" || warn "pip: failed to install $pkg"
        done
    fi

    if should_install full; then
        for pkg in "${FULL_PY_PKGS[@]}"; do
            "$PIP" install "$pkg" || warn "pip: failed to install $pkg"
        done
    fi

    checkpoint "python_env"
fi

# =============================================================================
# RUBY TOOLS
# =============================================================================

if should_install full && ! is_done "ruby_tools"; then
    info "Installing Ruby gems..."

    # Pin versions for reproducibility
    gem install evil-winrm -v 3.5 || warn "gem: failed to install evil-winrm"
    gem install wpscan -v 3.11.0 --no-document || warn "gem: failed to install wpscan"

    checkpoint "ruby_tools"
fi

# =============================================================================
# METASPLOIT
# Verify the installer checksum before executing it.
# The SHA256 below is for the official msfinstall script; update if Rapid7
# releases a new version.
# Latest checksum: https://github.com/rapid7/metasploit-omnibus
# =============================================================================

MSF_INSTALLER_SHA256="REPLACE_WITH_CURRENT_SHA256_FROM_RAPID7"

if should_install full && ! command -v msfconsole &>/dev/null; then
    info "Installing Metasploit..."

    MSF_TMP="/tmp/msfinstall"

    curl -fsSL \
        https://raw.githubusercontent.com/rapid7/metasploit-omnibus/master/config/templates/metasploit-framework-wrappers/msfupdate.erb \
        -o "$MSF_TMP"

    if [[ "$MSF_INSTALLER_SHA256" != "REPLACE_WITH_CURRENT_SHA256_FROM_RAPID7" ]]; then
        verify_checksum "$MSF_TMP" "$MSF_INSTALLER_SHA256"
    else
        warn "Metasploit installer checksum not set. Update MSF_INSTALLER_SHA256 before running in production."
        warn "Skipping Metasploit install. Set the checksum to proceed."
        rm -f "$MSF_TMP"
        MSF_TMP=""
    fi

    if [[ -n "${MSF_TMP:-}" && -f "$MSF_TMP" ]]; then
        chmod +x "$MSF_TMP"
        "$MSF_TMP"
        rm -f "$MSF_TMP"
    fi
fi

# =============================================================================
# BURP SUITE
# =============================================================================

if should_install web && ! command -v burpsuite &>/dev/null; then
    info "Installing Burp Suite Community..."

    apt install -y snapd || true
    systemctl enable --now snapd || true
    snap install burpsuite-community || warn "snap: failed to install burpsuite-community"
fi

# =============================================================================
# MOBILE SECURITY
# =============================================================================

if should_install full && ! is_done "mobile"; then
    info "Setting up mobile security tools..."

    docker pull opensecurity/mobile-security-framework-mobsf:latest || \
        warn "docker: failed to pull MobSF image"

    "${PYTHON_ENV}/bin/pip" install objection || \
        warn "pip: failed to install objection"

    checkpoint "mobile"
fi

# =============================================================================
# WORDLISTS
# =============================================================================

if should_install recon && ! is_done "wordlists"; then
    info "Downloading wordlists..."

    git clone --depth 1 \
        https://github.com/danielmiessler/SecLists.git \
        "${WORDLIST_DIR}/SecLists" || warn "git: failed to clone SecLists"

    git clone --depth 1 \
        https://github.com/swisskyrepo/PayloadsAllTheThings.git \
        "${WORDLIST_DIR}/PayloadsAllTheThings" || warn "git: failed to clone PayloadsAllTheThings"

    git clone --depth 1 \
        https://github.com/fuzzdb-project/fuzzdb.git \
        "${WORDLIST_DIR}/fuzzdb" || warn "git: failed to clone fuzzdb"

    checkpoint "wordlists"
fi

# =============================================================================
# EYEWITNESS
# =============================================================================

if should_install recon && [[ ! -d "/opt/EyeWitness" ]]; then
    info "Installing EyeWitness..."

    git clone https://github.com/RedSiege/EyeWitness.git /opt/EyeWitness

    "${PYTHON_ENV}/bin/pip" install -r /opt/EyeWitness/Python/requirements.txt || \
        warn "pip: failed to install EyeWitness requirements"
fi

# =============================================================================
# TESTSSL
# =============================================================================

if should_install web && ! command -v testssl &>/dev/null; then
    info "Installing testssl.sh..."

    git clone --depth 1 \
        https://github.com/drwetter/testssl.sh.git \
        /opt/testssl.sh

    ln -sf /opt/testssl.sh/testssl.sh /usr/local/bin/testssl
fi

# =============================================================================
# RUSTSCAN
# =============================================================================

if should_install recon && ! command -v rustscan &>/dev/null; then
    info "Installing RustScan..."

    RUSTSCAN_VERSION="2.2.3"

    case "$ARCH" in
        amd64) RUSTSCAN_FILE="rustscan_${RUSTSCAN_VERSION}_amd64.deb" ;;
        arm64) RUSTSCAN_FILE="rustscan_${RUSTSCAN_VERSION}_arm64.deb" ;;
        *)
            warn "Unsupported architecture for RustScan: $ARCH"
            RUSTSCAN_FILE=""
            ;;
    esac

    if [[ -n "$RUSTSCAN_FILE" ]]; then
        wget \
            "https://github.com/RustScan/RustScan/releases/download/${RUSTSCAN_VERSION}/${RUSTSCAN_FILE}" \
            -O /tmp/rustscan.deb

        dpkg -i /tmp/rustscan.deb || apt install -f -y

        rm -f /tmp/rustscan.deb
    fi
fi

# =============================================================================
# NUCLEI TEMPLATES
# =============================================================================

if command -v nuclei &>/dev/null; then
    info "Updating Nuclei templates..."
    nuclei -update-templates || warn "nuclei: failed to update templates"
fi

# =============================================================================
# WIRESHARK PERMISSIONS
# =============================================================================

if [[ -n "${SUDO_USER:-}" ]]; then
    usermod -aG wireshark "$SUDO_USER" || true
fi

# =============================================================================
# AMASS (was referenced in verify but never installed — fixed here)
# =============================================================================

if should_install recon && ! command -v amass &>/dev/null; then
    info "Installing amass..."
    install_apt_tool amass || \
        install_go_tool github.com/owasp-amass/amass/v4/...@master || \
        warn "Failed to install amass via apt and go."
fi

# =============================================================================
# CLEANUP
# =============================================================================

info "Running cleanup..."

apt autoremove -y
apt autoclean -y

# =============================================================================
# VERIFICATION
# =============================================================================

info "Verifying installed tools..."

ALWAYS_VERIFY=(
    nmap
    curl
    wget
    git
    python3
)

RECON_VERIFY=(
    subfinder
    httpx
    amass
    rustscan
    dnsx
    gau
    waybackurls
    assetfinder
)

WEB_VERIFY=(
    ffuf
    nuclei
    sqlmap
    gobuster
    feroxbuster
    testssl
)

FULL_VERIFY=(
    msfconsole
    wireshark
    hashcat
    john
    responder
    kerbrute
    chisel
)

for tool in "${ALWAYS_VERIFY[@]}"; do
    verify_tool "$tool"
done

if should_install recon; then
    for tool in "${RECON_VERIFY[@]}"; do
        verify_tool "$tool"
    done
fi

if should_install web; then
    for tool in "${WEB_VERIFY[@]}"; do
        verify_tool "$tool"
    done
fi

if should_install full; then
    for tool in "${FULL_VERIFY[@]}"; do
        verify_tool "$tool"
    done
fi

# =============================================================================
# SUMMARY
# =============================================================================

echo ""
echo -e "${GREEN}=====================================================${NC}"
echo -e "${GREEN}      CYBERSECURITY TOOLBOX INSTALL COMPLETE         ${NC}"
echo -e "${GREEN}=====================================================${NC}"
echo ""

echo "Install mode: $INSTALL_MODE"
echo ""

echo "Workspace:"
echo "  ${USER_HOME}/tools"
echo "  ${USER_HOME}/labs"
echo "  ${USER_HOME}/loot"
echo "  ${USER_HOME}/reports"
echo "  ${USER_HOME}/targets"
echo ""

echo "Python venv: source ${PYTHON_ENV}/bin/activate"
echo ""

if should_install full; then
    echo "MobSF: docker run -it -p 8000:8000 opensecurity/mobile-security-framework-mobsf:latest"
    echo ""
fi

echo "Logs: $LOGFILE"
echo ""

echo "Relogin required for:"
echo "  - Docker group changes"
echo "  - Wireshark permissions"
echo "  - PATH updates (Go, venv)"
echo ""

info "Installation finished successfully."
