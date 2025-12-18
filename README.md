# OpenWrt Backup & Restore Tool

A robust shell script for backing up and restoring OpenWrt router configurations and packages via SSH, without consuming router flash storage.

## Features

- **Stream-based architecture**: Backups stream directly to your PC via SSH - no flash storage wasted on the router
- **Two backup modes**:
  - **Online Backup**: Lightweight backup that stores only configuration files and package lists (requires internet during restore)
  - **Offline Backup**: Complete backup including all `.ipk` package files for fully offline restoration
- **Comprehensive configuration capture**: Backs up all critical OpenWrt settings including:
  - Network, firewall, and wireless configurations
  - User accounts, SSH keys, and credentials
  - Custom scripts, cron jobs, and web server files
  - Installed packages and custom repositories
  - User data in `/overlay/upper`

## Requirements

- OpenWrt router with SSH access enabled
- SSH client on your PC (Linux, macOS, or Windows with WSL/Git Bash)
- Internet connection on router (required for offline backup package downloads)

## Installation

1. Download the script to your PC:
```bash
curl -O https://raw.githubusercontent.com/rames1363/openwrt_backup_restore/main/openwrt_backup_restore.sh
```

2. Make it executable (optional, not required for piped execution):
```bash
chmod +x openwrt_backup_restore.sh
```

## Usage

### Online Backup (Small, Requires Internet for Restore)

Backs up configurations and creates a list of installed packages. Packages will be downloaded from the internet during restore.

```bash
ssh root@192.168.1.1 "sh -s -- --online-backup" < openwrt_backup_restore.sh > backup-online.tar.gz
```

**Backup size**: Typically 1-10 MB

### Offline Backup (Large, No Internet Required for Restore)

Backs up configurations AND downloads all `.ipk` package files. Fully offline restoration is possible.

```bash
ssh root@192.168.1.1 "sh -s -- --offline-backup" < openwrt_backup_restore.sh > backup-offline.tar.gz
```

**Backup size**: Typically 50-200 MB (depends on installed packages)

### Restore

Restores configuration files and packages from a backup archive. The script automatically detects whether it's an online or offline backup.

```bash
cat backup-online.tar.gz | ssh root@192.168.1.1 "sh -s -- --restore" < openwrt_backup_restore.sh
```

**After restore**, you may need to manually reboot your router:
```bash
ssh root@192.168.1.1 "reboot"
```

## What Gets Backed Up

- `/etc/config/*` - All system configurations
- `/etc/dropbear/` - SSH keys and settings
- `/etc/shadow`, `/etc/passwd`, `/etc/group` - User accounts
- `/etc/hosts` - Custom DNS entries
- `/etc/crontabs/` - Scheduled tasks
- `/etc/firewall.*` - Firewall rules
- `/etc/openvpn/`, `/etc/ipsec.conf` - VPN configurations
- `/etc/nginx/`, `/etc/uhttpd.conf` - Web server configs
- `/www/` - Web interface customizations
- `/overlay/upper/` - User data and modifications
- Package lists (and `.ipk` files in offline mode)

## How It Works

1. **Backup Process**:
   - Script executes on the router via SSH
   - Creates a temporary directory in `/tmp` (RAM disk)
   - Copies configuration files to temp directory
   - Generates package list (and downloads packages for offline mode)
   - Creates tar.gz archive and streams to stdout
   - PC receives the stream and saves to a file
   - Temporary directory is automatically cleaned up

2. **Restore Process**:
   - Backup archive is piped to the router via SSH
   - Script extracts archive to temporary directory
   - Detects backup type (online/offline)
   - Restores all configuration files
   - Reinstalls packages (from internet or bundled .ipk files)
   - Reloads network and firewall services
   - Cleans up temporary files

## Important Notes

- **Test your backups**: Always verify a backup can be restored on a test system before relying on it
- **Internet requirement**: Offline backups require internet during backup creation (for downloading packages), but NOT during restore
- **Router space**: The script uses `/tmp` (RAM disk) to avoid flash wear and space issues
- **Reboot recommended**: After restore, manually reboot for full stability
- **Root access**: This script requires root SSH access to your router

## Troubleshooting

### "opkg update failed" during offline backup
- Ensure your router has a working internet connection
- Check that your OpenWrt package repositories are correctly configured
- Verify DNS resolution is working: `nslookup google.com`

### "Some packages failed to install" during online restore
- Check internet connectivity on the router
- Verify package repositories match your OpenWrt version
- Some packages may have been deprecated or renamed

### Connection refused or timeout
- Verify SSH is enabled: System → Administration → SSH Access
- Check router IP address is correct
- Ensure firewall allows SSH connections from your PC

## License

MIT License - See [LICENSE](LICENSE) file for details

## Contributing

Contributions are welcome! Please feel free to submit issues or pull requests.

## Disclaimer

This script is provided as-is without warranty. Always maintain multiple backups and test your restore process before depending on it in production.

---

**Made with ❤️ for the OpenWrt community**
