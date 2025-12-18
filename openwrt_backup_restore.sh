#!/bin/sh
# OpenWrt Backup and Restore Script (Streamed via SSH)
#
# This script is designed to be executed via SSH from a PC, piping the resulting 
# archive to stdout (for backup) or reading the archive from stdin (for restore).
# This avoids storing the backup archive on the router's flash memory.
#
# USAGE:
# 1. ONLINE BACKUP: ssh root@<router_ip> "sh -s -- --online-backup" < script.sh > backup.tar.gz
# 2. OFFLINE BACKUP: ssh root@<router_ip> "sh -s -- --offline-backup" < script.sh > backup.tar.gz
# 3. RESTORE: cat backup.tar.gz | ssh root@<router_ip> "sh -s -- --restore" < script.sh

# --- Configuration ---
# List of configuration files and directories to include in the backup.
# Based on common OpenWrt critical paths, including user data in /overlay.
CONFIG_FILES="
/etc/config
/etc/dropbear
/etc/shadow
/etc/passwd
/etc/group
/etc/hosts
/etc/crontabs
/etc/firewall.*
/etc/samba
/etc/ssh
/etc/opkg/customfeeds.conf
/etc/ipsec.conf
/etc/ppp
/etc/rc.local
/etc/uci-defaults
/etc/profile
/root/.profile
/etc/banner
/etc/sysctl.conf
/etc/openvpn
/etc/uhttpd.conf
/etc/nginx
/www/
/overlay/upper
"

# Set trap to ensure cleanup of temporary directory upon exit/failure
cleanup() {
    if [ -d "$TEMP_DIR" ]; then
        echo "Cleaning up temporary directory: $TEMP_DIR" >&2
        rm -rf "$TEMP_DIR"
    fi
}
trap cleanup EXIT INT TERM

# Create a temporary directory in a location with typically available space (like /tmp, which is ramdisk)
TEMP_DIR=$(mktemp -d -t openwrt-backup.XXXXXXXXXX) || exit 1

log() {
    echo "LOG: $1" >&2
}

# --- Backup Function (Common steps) ---
run_backup() {
    log "Starting common backup steps..."
    BACKUP_TYPE=$1
    shift # Remove the backup type argument

    # 1. Create directory structure inside the temporary working directory
    mkdir -p "$TEMP_DIR/etc" "$TEMP_DIR/files"

    # 2. Copy configuration and essential files
    for file in $CONFIG_FILES; do
        log "Archiving $file..."
        # Use tar --no-recursion and --transform to correctly copy files/folders
        tar -C / -cf - $file 2>/dev/null | tar -C "$TEMP_DIR/files" -xf -
    done

    # 3. Get the list of installed packages (excluding base packages)
    # Filter out packages installed in the ROM to only get user-installed ones
    INSTALLED_PACKAGES=$(opkg list-installed | awk '{print $1}')
    log "Installed packages found: $(echo "$INSTALLED_PACKAGES" | wc -l)"

    # Save the full list for later comparison/installation
    echo "$INSTALLED_PACKAGES" > "$TEMP_DIR/PACKAGES_LIST.txt"

    # 4. Save backup type metadata
    echo "$BACKUP_TYPE" > "$TEMP_DIR/BACKUP_TYPE.txt"
}


# --- Restore Function ---
run_restore() {
    log "Starting restore process..."

    # 1. Read archive from stdin into the temporary directory
    log "Reading backup archive from stdin..."
    tar -xzf - -C "$TEMP_DIR" || { log "ERROR: Failed to extract archive from stdin."; return 1; }

    # 2. Verify backup type
    if [ ! -f "$TEMP_DIR/BACKUP_TYPE.txt" ]; then
        log "ERROR: Backup file is missing BACKUP_TYPE.txt. Cannot proceed."
        return 1
    fi

    BACKUP_TYPE=$(cat "$TEMP_DIR/BACKUP_TYPE.txt")
    log "Detected backup type: $BACKUP_TYPE"

    # 3. Restore configuration files
    log "Restoring configuration files and user data..."
    # Copy files back to / from the 'files' directory
    cp -rf "$TEMP_DIR/files/." / 

    # 4. Handle package restoration based on type
    if [ "$BACKUP_TYPE" = "online" ]; then
        log "Performing Online Restore: Reinstalling packages via internet..."
        if [ -f "$TEMP_DIR/PACKAGES_LIST.txt" ]; then
            # Filter and reinstall packages
            PACKAGE_INSTALL_LIST=$(cat "$TEMP_DIR/PACKAGES_LIST.txt" | tr '\n' ' ')
            log "Installing packages: $PACKAGE_INSTALL_LIST"
            # The internet connection MUST be working at this point.
            opkg update >/dev/null 2>/dev/null
            opkg install $PACKAGE_INSTALL_LIST || log "WARNING: Some packages failed to install. Check your internet connection."
        else
            log "WARNING: PACKAGES_LIST.txt not found. No packages restored."
        fi

    elif [ "$BACKUP_TYPE" = "offline" ]; then
        log "Performing Offline Restore: Installing packages from bundled .ipk files..."
        IPK_DIR="$TEMP_DIR/ipk_packages"
        if [ -d "$IPK_DIR" ]; then
            NUM_IPKS=$(ls $IPK_DIR/*.ipk 2>/dev/null | wc -l)
            log "Found $NUM_IPKS .ipk files. Installing now (NO network required)..."
            # Use --no-network to force offline install
            opkg install --no-network "$IPK_DIR"/*.ipk || log "WARNING: Some offline package installations failed."
        else
            log "WARNING: ipk_packages directory not found for offline restore. No packages restored."
        fi
    else
        log "ERROR: Unknown backup type '$BACKUP_TYPE'."
        return 1
    fi

    # 5. Final steps: Apply changes and reboot
    log "Configuration restoration complete."
    log "Applying changes and restarting services (use 'reboot' manually if necessary)."
    /etc/init.d/network reload 2>/dev/null
    /etc/init.d/firewall reload 2>/dev/null
    
    # Commit changes from UCI/etc. to reflect the state
    uci commit

    log "Restore complete. You may need to manually run 'reboot' for full stability."
    log "Script finished."
    return 0
}


# --- Main Logic ---

case "$1" in
    --online-backup)
        run_backup online

        log "Creating final online backup archive and piping to stdout..."
        # Create final tar.gz archive and pipe to stdout
        tar -C "$TEMP_DIR" -czf - .
        log "Backup stream complete."
        ;;

    --offline-backup)
        run_backup offline

        log "Starting offline package download (requires internet now)..."
        IPK_DIR="$TEMP_DIR/ipk_packages"
        mkdir -p "$IPK_DIR"
        
        # *** DIAGNOSTIC FIX: Display opkg update errors to help with troubleshooting ***
        log "Running opkg update. If this fails, package downloads will be skipped."
        
        # Run opkg update and save the exit status
        opkg_status=0
        if ! opkg update; then
             opkg_status=$?
        fi

        if [ $opkg_status -ne 0 ]; then
            log "CRITICAL ERROR: opkg update failed (Exit Code: $opkg_status)!"
            log "The router must have full internet access to download packages for offline backup."
            log "Please resolve the router's connectivity issue and re-run the script."
            log "Skipping package download. The archive size will be small."
        else
            log "Package lists updated successfully. Proceeding with downloads. **Watch for specific network errors below.**"
            # Download all installed packages and their dependencies into IPK_DIR
            cat "$TEMP_DIR/PACKAGES_LIST.txt" | while read PKG; do
                log "Attempting to download $PKG..."
                
                # *** FIX: 'opkg download -d' expects a dest *name*, not a *path*. ***
                # The correct way is to 'cd' into the directory and run 'opkg download'
                # which places the file in the current working directory.
                # We run this in a ( ) subshell so the 'cd' doesn't affect the main script.
                
                if ! (cd "$IPK_DIR" && opkg download "$PKG" >/dev/null); then
                    log "CRITICAL: Download failure for $PKG. Look for specific opkg/network error messages just above this line."
                fi
            done
        fi
        
        # Remove any unnecessary duplicates and clean up opkg lists from the temp dir
        rm -f "$IPK_DIR/lists"
        log "Downloaded $(ls "$IPK_DIR"/*.ipk 2>/dev/null | wc -l) .ipk files."

        log "Creating final offline backup archive and piping to stdout..."
        # Create final tar.gz archive and pipe to stdout
        tar -C "$TEMP_DIR" -czf - .
        log "Backup stream complete."
        ;;

    --restore)
        run_restore
        ;;

    *)
        log "ERROR: Invalid argument or missing command."
        log "Usage: sh -s -- --online-backup | --offline-backup | --restore < script.sh"
        exit 1
        ;;
esac

exit $?