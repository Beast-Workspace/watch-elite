#!/bin/bash

# ======================================================
# Advanced Antigravity Manager for Kali Linux
# ======================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_banner() {
    echo -e "${BLUE}
    ╔══════════════════════════════════════════════════╗
    ║     Advanced Antigravity Manager for Kali       ║
    ║         Complete Clean + Spoof + Fresh          ║
    ╚══════════════════════════════════════════════════╝
    ${NC}"
}

print_menu() {
    echo -e "${GREEN}[1]${NC} Complete removal of all Antigravity footprints"
    echo -e "${GREEN}[2]${NC} Fresh install Antigravity (remove old completely first)"
    echo -e "${GREEN}[3]${NC} Spoof device ID (Antigravity thinks it's a new device)"
    echo -e "${GREEN}[4]${NC} Full reset + Spoof + Fresh install (ALL IN ONE)"
    echo -e "${RED}[0]${NC} Exit"
    echo ""
}

log() { echo -e "${YELLOW}[*]${NC} $1"; }
success() { echo -e "${GREEN}[✓]${NC} $1"; }
error() { echo -e "${RED}[✗]${NC} $1"; }
warning() { echo -e "${YELLOW}[!]${NC} $1"; }

# Check root
if [[ $EUID -ne 0 ]]; then
    error "This script must be run as root (sudo)"
    exit 1
fi

# Function 1: Complete removal
complete_removal() {
    log "Starting complete Antigravity footprint removal..."
    
    # Stop processes
    pkill -9 -f antigravity 2>/dev/null || true
    pkill -9 -f AntiGravity 2>/dev/null || true
    systemctl stop antigravity* 2>/dev/null || true
    
    # Remove package
    dpkg -l 2>/dev/null | grep -i antigravity | awk '{print $2}' | xargs -r dpkg --purge --force-all 2>/dev/null || true
    
    # Remove repository
    rm -f /etc/apt/sources.list.d/antigravity.list
    rm -f /etc/apt/keyrings/antigravity-repo-key.gpg
    
    # Remove directories (fixed - no wildcards in quotes)
    rm -rf "$HOME/.antigravity" 2>/dev/null
    rm -rf "$HOME/.config/antigravity" 2>/dev/null
    rm -rf "$HOME/.local/share/antigravity" 2>/dev/null
    rm -rf "$HOME/.cache/antigravity" 2>/dev/null
    rm -rf "/opt/antigravity" 2>/dev/null
    rm -rf "/usr/local/antigravity" 2>/dev/null
    rm -rf "/var/lib/antigravity" 2>/dev/null
    rm -rf "/var/log/antigravity" 2>/dev/null
    rm -rf "/etc/antigravity" 2>/dev/null
    rm -rf "$HOME/.java/.userPrefs/antigravity" 2>/dev/null
    rm -rf "/tmp/antigravity"* 2>/dev/null
    rm -rf "/var/tmp/antigravity"* 2>/dev/null
    
    # Remove config files
    rm -f "$HOME/.antigravityrc" 2>/dev/null
    rm -f "$HOME/.config/antigravity.conf" 2>/dev/null
    rm -f "/etc/antigravity.conf" 2>/dev/null
    
    # Remove logs
    find /var/log -name "*antigravity*" -exec rm -f {} \; 2>/dev/null
    journalctl --vacuum-time=1s 2>/dev/null || true
    
    # Clean history
    sed -i '/antigravity/d' ~/.bash_history 2>/dev/null || true
    history -c 2>/dev/null || true
    
    success "All Antigravity footprints removed"
}

# Function 2: Fresh install
fresh_install() {
    log "Installing fresh Antigravity from official repository"
    
    complete_removal
    
    # Add repository key
    mkdir -p /etc/apt/keyrings
    curl -fsSL https://us-central1-apt.pkg.dev/doc/repo-signing-key.gpg | gpg --dearmor --yes -o /etc/apt/keyrings/antigravity-repo-key.gpg
    
    # Add repository
    echo "deb [signed-by=/etc/apt/keyrings/antigravity-repo-key.gpg] https://us-central1-apt.pkg.dev/projects/antigravity-auto-updater-dev/ antigravity-debian main" | tee /etc/apt/sources.list.d/antigravity.list > /dev/null
    
    # Update and install
    apt update
    apt install -y antigravity
    
    success "Antigravity installed successfully"
}

# Function 3: Spoof device ID
spoof_device_id() {
    log "Spoofing device identifiers..."
    
    # Backup
    BACKUP_DIR="/root/antigravity_backup_$(date +%Y%m%d_%H%M%S)"
    mkdir -p "$BACKUP_DIR"
    
    # Spoof machine ID
    if [[ -f /etc/machine-id ]]; then
        cp /etc/machine-id "$BACKUP_DIR/" 2>/dev/null
        cat /dev/urandom | tr -dc 'a-f0-9' | fold -w 32 | head -n 1 > /etc/machine-id
        success "Spoofed /etc/machine-id"
    fi
    
    # Spoof D-Bus ID
    if [[ -f /var/lib/dbus/machine-id ]]; then
        cp /var/lib/dbus/machine-id "$BACKUP_DIR/" 2>/dev/null
        cat /dev/urandom | tr -dc 'a-f0-9' | fold -w 32 | head -n 1 > /var/lib/dbus/machine-id
        success "Spoofed /var/lib/dbus/machine-id"
    fi
    
    # Spoof hostname
    NEW_HOSTNAME="kali-$(cat /dev/urandom | tr -dc 'a-z0-9' | fold -w 8 | head -n 1)"
    hostname "$NEW_HOSTNAME"
    echo "$NEW_HOSTNAME" > /etc/hostname
    success "Spoofed hostname to: $NEW_HOSTNAME"
    
    # Spoof MAC address
    INTERFACE=$(ip route | grep default | awk '{print $5}' | head -1)
    if [[ -n "$INTERFACE" ]]; then
        ip link set "$INTERFACE" down
        if command -v macchanger &>/dev/null; then
            macchanger -r "$INTERFACE"
        else
            NEW_MAC=$(hexdump -n6 -e '6/1 ":%02x"' /dev/urandom | cut -c2-)
            ip link set dev "$INTERFACE" address "$NEW_MAC"
        fi
        ip link set "$INTERFACE" up
        success "Spoofed MAC address for $INTERFACE"
    fi
    
    # Clear caches
    rm -rf /tmp/antigravity* 2>/dev/null
    rm -rf "$HOME/.cache/antigravity" 2>/dev/null
    
    success "Device spoofing complete. Backup saved to: $BACKUP_DIR"
    warning "REBOOT RECOMMENDED for full effect"
}

# Function 4: All in one
full_reset_spoof_install() {
    log "Starting FULL RESET + SPOOF + INSTALL"
    complete_removal
    spoof_device_id
    fresh_install
    success "All operations completed!"
}

# Main menu
clear
print_banner
while true; do
    print_menu
    read -p "Choose option [0-4]: " choice
    case $choice in
        1) complete_removal ;;
        2) fresh_install ;;
        3) spoof_device_id ;;
        4) full_reset_spoof_install ;;
        0) echo -e "${GREEN}Exiting...${NC}"; exit 0 ;;
        *) error "Invalid option" ;;
    esac
    echo ""
    read -p "Press Enter to continue..."
    clear
    print_banner
done
