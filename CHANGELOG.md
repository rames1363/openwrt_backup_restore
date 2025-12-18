# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2025-12-18

### Added
- Initial release
- Online backup mode (configuration + package list)
- Offline backup mode (configuration + .ipk files)
- Restore functionality with automatic backup type detection
- Stream-based architecture to avoid router flash storage
- Automatic cleanup of temporary files
- Comprehensive error handling and logging
- Support for critical OpenWrt configuration paths
- Package dependency handling
- Network and firewall service reload after restore

### Features
- Zero flash storage consumption on router
- SSH-based streaming for backups and restores
- Trap handlers for cleanup on script interruption
- Support for both internet-based and offline package restoration
- Detailed logging to stderr for troubleshooting
- User data backup from /overlay/upper

### Known Issues
- Manual reboot recommended after restore for full stability
- Some packages may fail to install if repositories have changed
