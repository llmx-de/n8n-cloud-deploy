# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.0] - 2025-01-31

### Added
- ✨ **One-liner installation** via `install.sh` - no need to clone repository
- 🎯 **Interactive machine type selection** with pricing and specs for 7 VM sizes
- 🔍 **Automatic DNS propagation verification** with retry logic
- 🧹 **Selective cleanup script** - choose what to delete (instance, firewall, IP)
- 📊 **Resource detection** - smart detection of existing resources to prevent duplicates
- 📝 **Comprehensive documentation** - README, INSTALL.md, CONTRIBUTING.md, SECURITY.md
- 🎨 **SEO-optimized README** with badges, clear value prop, and visual hierarchy
- ❓ **FAQ section** with common questions and answers
- 📋 **Detailed cost breakdown** for all machine types

### Changed
- 📖 **Completely redesigned README** - now marketing-focused with quick start
- 🔄 **Moved detailed instructions** to INSTALL.md for better organization
- ⚡ **Improved deployment flow** with clearer progress indicators
- 🔐 **Enhanced security documentation** with hardening checklist
- 🎨 **Better UX** with emojis, tables, and visual separators

### Fixed
- 🐛 **Docker permission issues** - now uses `sg docker -c` to avoid group membership issues
- 🐛 **Hidden file copying** - `.env` file now copies correctly with `shopt -s dotglob`
- 🐛 **Ubuntu version** - changed from 24.04 (unavailable) to 22.04 LTS
- 🔧 **Variable quoting** throughout scripts to prevent injection vulnerabilities
- ✅ **Input validation** for all user inputs (project ID, region, zone, domain)

### Security
- 🔒 Added comprehensive SECURITY.md with best practices
- 🔑 Document SSH restriction recommendations
- 🛡️ Added security checklist for post-deployment hardening

## [1.0.0] - 2025-01-30

### Added
- Initial release of n8n Cloud Deploy
- Basic deployment script (`provision-cloud.sh`)
- Remote setup script (`setup-instance.sh`)
- Basic cleanup script (`cleanup.sh`)
- Docker Compose configuration for n8n and Caddy
- Automatic HTTPS via Caddy and Let's Encrypt
- Basic README with deployment instructions

### Features
- Deploy n8n to Google Cloud Platform
- Automatic HTTPS setup
- Static IP reservation
- Firewall rule creation
- Interactive prompts for configuration
- DNS A record setup guidance

---

## Release Notes

### 2.0.0 - Major Upgrade 🚀

This is a **major upgrade** with significant improvements to user experience, documentation, and deployment process.

**Highlights:**
- **One-liner installation** - Deploy without cloning the repo
- **Machine type selection** - Choose your VM size with cost transparency
- **DNS verification** - No more guessing if DNS propagated
- **Selective cleanup** - Keep your static IP for future deployments
- **Production-ready documentation** - Complete guides for all scenarios

**Breaking Changes:**
None - fully backward compatible with 1.x deployments

**Migration from 1.x:**
No migration needed. Existing deployments continue to work. To use new features:
1. Delete old deployment: `bash cleanup.sh`
2. Deploy with new version: `curl -fsSL https://raw.githubusercontent.com/llmx-de/n8n-cloud-deploy/main/install.sh | bash`

---

## Upgrade Guide

### From 1.x to 2.x

**Option 1: Keep existing deployment** (No action needed)
- Your 1.x deployment will continue to work
- You won't get new features but everything keeps running

**Option 2: Upgrade to 2.x** (Recommended)
1. Backup your n8n data (see [INSTALL.md](INSTALL.md#backup-and-restore))
2. Note your static IP address
3. Run cleanup script: `bash cleanup.sh`
   - Delete instance: Yes
   - Delete firewall: No (optional)
   - Delete static IP: No (to keep same IP)
4. Deploy with 2.x: `curl -fsSL https://raw.githubusercontent.com/llmx-de/n8n-cloud-deploy/main/install.sh | bash`
5. Select same region/zone to reuse static IP
6. Restore your backup if needed

---

## Future Roadmap

### Planned Features

**3.0.0** (Q1 2025)
- [ ] Automated backup scheduling
- [ ] Monitoring and alerting setup
- [ ] Support for PostgreSQL backend
- [ ] n8n Queue Mode support

**Future Versions**
- [ ] AWS deployment support
- [ ] Azure deployment support
- [ ] DigitalOcean deployment support
- [ ] Terraform version
- [ ] Kubernetes deployment option
- [ ] Multi-region deployment

---

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for details on how to contribute to this project.

---

[2.0.0]: https://github.com/llmx-de/n8n-cloud-deploy/compare/v1.0.0...v2.0.0
[1.0.0]: https://github.com/llmx-de/n8n-cloud-deploy/releases/tag/v1.0.0
