# Contributing to OpenWrt Backup & Restore Tool

Thank you for your interest in contributing! This document provides guidelines for contributing to this project.

## How to Contribute

### Reporting Bugs

If you find a bug, please create an issue with:
- A clear, descriptive title
- Steps to reproduce the issue
- Expected behavior vs actual behavior
- Your OpenWrt version and router model
- Relevant log output (from stderr)

### Suggesting Enhancements

Enhancement suggestions are welcome! Please create an issue with:
- A clear description of the feature
- Use cases and benefits
- Any potential implementation ideas

### Pull Requests

1. **Fork the repository** and create your branch from `main`
2. **Test your changes** on actual OpenWrt hardware if possible
3. **Follow the existing code style**:
   - Use 4-space indentation
   - Add comments for complex logic
   - Include descriptive log messages
4. **Update documentation** if needed (README.md, CHANGELOG.md)
5. **Write a clear commit message** describing your changes

### Code Style Guidelines

- Use shell best practices (shellcheck compliance recommended)
- Quote variables to prevent word splitting: `"$VARIABLE"`
- Use `[ ]` for conditionals (POSIX-compliant)
- Prefix error messages with "ERROR:" or "WARNING:"
- Log to stderr (`>&2`) for diagnostic messages
- Keep stdout clean for piped data

### Testing

Before submitting, test your changes with:
- Fresh OpenWrt installation
- Router with existing configuration
- Both online and offline backup/restore modes
- Error conditions (no internet, invalid backup, etc.)

### Areas for Contribution

We welcome contributions in these areas:
- Additional configuration paths to backup
- Better error handling and recovery
- Performance improvements
- Support for more OpenWrt versions
- Documentation improvements
- Automated testing scripts
- Translation/internationalization

## Development Setup

```bash
# Clone your fork
git clone https://github.com/yourusername/openwrt-backup-restore.git
cd openwrt-backup-restore

# Create a feature branch
git checkout -b feature/your-feature-name

# Make changes and test
# (Test on actual OpenWrt router)

# Commit your changes
git add .
git commit -m "Add: Description of your changes"

# Push and create PR
git push origin feature/your-feature-name
```

## Code Review Process

- All submissions require review before merging
- Maintainers will provide feedback on PRs
- Changes may be requested for code quality or compatibility
- Once approved, maintainers will merge your PR

## Questions?

Feel free to open an issue for any questions about contributing!

## License

By contributing, you agree that your contributions will be licensed under the MIT License.
