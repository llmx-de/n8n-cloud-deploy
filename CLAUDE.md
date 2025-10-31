# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This project automates the deployment of a production-ready n8n workflow automation instance on Google Cloud Platform (GCP). It uses shell scripts to provision infrastructure and Docker Compose to run n8n with Caddy as a reverse proxy for automatic HTTPS.

## Architecture

The deployment consists of two phases executed by two main scripts:

### Local Orchestration (`provision-cloud.sh`)
Runs on the user's local machine using `gcloud` CLI to:
- Provision GCP resources: static IP address, firewall rules, and Compute Engine VM (e2-medium instance)
- Copy configuration templates and setup script to the VM
- Execute remote setup script on the VM

### Remote Configuration (`setup-instance.sh`)
Runs on the newly created VM to:
- Install Docker and Docker Compose
- Configure application files from templates using `sed` to replace placeholders
- Start n8n and Caddy containers

### Service Architecture
The Docker Compose stack (templates/docker-compose.yml) runs two services:
- **caddy**: Reverse proxy on ports 80/443 that provides automatic HTTPS via Let's Encrypt
- **n8n**: Workflow automation tool on localhost:5678, accessible only through Caddy

### Configuration Templates
Files in `templates/` use placeholder substitution (e.g., `__DOMAIN_NAME__`):
- **Caddyfile**: Caddy reverse proxy configuration
- **.env**: n8n environment variables (host, protocol, webhook URL, timezone)
- **docker-compose.yml**: Service definitions and volume mounts

## Running the Deployment

### Prerequisites
- Google Cloud SDK (`gcloud`) installed and configured
- Authenticated with GCP: `gcloud auth login`
- GCP project with billing enabled
- Compute Admin and Service Account User IAM roles
- A registered domain name

### Installation Methods

**Method 1: One-Liner (Recommended)**
```bash
curl -fsSL https://raw.githubusercontent.com/llmx-de/n8n-cloud-deploy/main/install.sh | bash
```

The one-liner:
1. Downloads all files to `~/n8n-cloud-deploy`
2. Sets permissions
3. Optionally starts deployment immediately

**Method 2: Manual Clone**
```bash
git clone https://github.com/llmx-de/n8n-cloud-deploy.git
cd n8n-cloud-deploy
bash provision-cloud.sh
```

### Deploy n8n Instance

The script provides an **interactive deployment experience**:

1. **Project Selection**:
   - Auto-detects available GCP projects
   - If multiple projects: shows numbered menu
   - If single project: auto-selects it
   - Fallback: manual entry if fetch fails

2. **Region Selection**:
   - Fetches all available GCP regions
   - Shows numbered menu with helpful tips (Europe/US/Asia regions)
   - Auto-sorted alphabetically

3. **Zone Selection**:
   - Dynamically fetches zones for selected region
   - Shows numbered menu specific to chosen region
   - Auto-sorted alphabetically

4. **Machine Type Selection**:
   - Choose from 7 curated machine types
   - Shows specs for each: vCPUs, Memory, Est. Cost/Month, Recommended usage
   - Options: e2-micro, e2-small, e2-medium (default), e2-standard-2, e2-standard-4, n2-standard-2, n2-standard-4
   - Default: e2-medium (1 vCPU, 4GB, ~$24-30/month)
   - Press Enter to use default

5. **Domain Entry**:
   - Manual text input
   - Validated for proper format (e.g., n8n.example.com)

6. **Configuration Confirmation**:
   - Displays summary of all selections including machine type
   - Requires explicit confirmation (y/N) before proceeding

The script then:
1. Checks if resources already exist (won't create duplicates)
2. Creates static IP, firewall rule, and VM instance
3. Displays the static IP for DNS configuration
4. Waits for you to update DNS A record
5. **Automatically verifies DNS propagation** (up to 10 attempts)
6. Configures the remote instance and deploys n8n

### Cleanup/Decommission
```bash
bash cleanup.sh
```

Interactive script with **selective deletion** - choose what to keep:
1. Requires initial confirmation ("yes") before showing options
2. Auto-selects project if only one exists, otherwise shows menu
3. **Auto-detects region/zone** from existing n8n-instance (smart!)
4. **Detects existing resources** - shows what exists with details (machine type, IP address)
5. **Ask for each resource** - choose to delete or keep:
   - Compute Engine instance
   - Firewall rule
   - Static IP address (with cost warning if kept)
6. **Deletion summary** - shows what will be deleted vs. kept
7. Final confirmation required before deletion
8. **Smart reminders** - warns about costs for kept static IPs, DNS cleanup if IP deleted

**Common use cases:**
- Keep static IP for future deployment (reuse same IP/DNS)
- Keep firewall rule for faster redeployment
- Delete only instance to stop compute charges but preserve infrastructure

## Managing Deployed Instance

### SSH Access
```bash
gcloud compute ssh n8n-instance --zone=<your-zone>
cd /opt/n8n
```

### Update n8n Version
```bash
docker compose pull n8n
docker compose up -d --force-recreate n8n
```

### View Logs
```bash
# n8n logs
docker compose logs -f n8n

# Caddy logs
docker compose logs -f caddy
```

### Backup Data
```bash
docker compose stop n8n
sudo tar -czvf /backups/n8n_backup_$(date +%Y%m%d%H%M%S).tar.gz -C /var/lib/docker/volumes/n8n-cloud-deploy_n8n_data/_data .
docker compose start n8n
```

### Restore Data
```bash
docker compose stop n8n
sudo rm -rf /var/lib/docker/volumes/n8n-cloud-deploy_n8n_data/_data/*
# Extract backup to volume directory
docker compose start n8n
```

## Decommissioning

Delete all GCP resources:
```bash
gcloud compute instances delete n8n-instance
gcloud compute firewall-rules delete allow-web-traffic
gcloud compute addresses delete n8n-static-ip --region=<your-region>
```

## Key Implementation Details

### Infrastructure
- Uses Ubuntu 22.04 LTS (Jammy Jellyfish) as the base image
- Machine type: User-selectable (7 options from e2-micro to n2-standard-4)
  - Default: e2-medium (1 vCPU, 4GB RAM, ~$25-35/month)
  - Range: ~$8-10/month (e2-micro) to ~$147-185/month (n2-standard-4)
- Firewall allows ports 22 (SSH), 80 (HTTP), 443 (HTTPS)
- All data persists in Docker volumes: `n8n_data`, `caddy_data`, `caddy_config`
- n8n is NOT exposed directly; only accessible through Caddy proxy
- Static IP prevents IP changes and enables persistent DNS configuration

### Code Quality & Safety Features
- **Interactive menus**: Numbered selection menus for projects, regions, and zones (prevents typos)
- **Auto-detection**: Fetches available options from GCP API in real-time
- **Input validation**: Domain format validated with regex
- **Configuration confirmation**: Shows summary before proceeding, requires explicit approval
- **Variable quoting**: All shell variables properly quoted to prevent injection
- **Resource existence checks**: Won't create duplicate resources; gracefully handles re-runs
- **DNS verification**: Automatic DNS propagation check with 10 retry attempts
- **Error handling**: `set -e` ensures script exits on errors; graceful fallback for API failures
- **Idempotency**: Static IP and firewall rules reused if already exist

### Security
- See `SECURITY.md` for comprehensive security best practices
- Default firewall opens SSH to 0.0.0.0/0 - **should be restricted post-deployment**
- HTTPS automatically configured via Caddy + Let's Encrypt
- Let's Encrypt uses HTTP-01 challenge (requires ports 80 + DNS A record)

### Repository Files

**Core Scripts:**
- `install.sh`: One-liner installer - downloads all files and optionally starts deployment
- `provision-cloud.sh`: Main deployment script (local orchestration with interactive menus)
- `setup-instance.sh`: Remote configuration script (runs on VM, sets up Docker & services)
- `cleanup.sh`: Selective resource removal (choose what to keep/delete)

**Documentation:**
- `README.md`: SEO-optimized landing page with quick start, features, pricing, FAQ
- `INSTALL.md`: Detailed step-by-step installation and management guide
- `SECURITY.md`: Security best practices, hardening checklist, SSH restriction guide
- `CONTRIBUTING.md`: Contribution guidelines, coding standards, development setup
- `CHANGELOG.md`: Version history, release notes, upgrade guides
- `CLAUDE.md`: This file - AI assistant guidance for working with the codebase
- `GEMINI.md`: Legacy documentation (consider for removal/consolidation)
- `LICENSE`: MIT License
- `.gitignore`: Prevents committing sensitive files (.env, credentials, etc.)

**Templates:**
- `templates/docker-compose.yml`: Service definitions for n8n and Caddy
- `templates/Caddyfile`: Reverse proxy configuration with automatic HTTPS
- `templates/.env`: n8n environment variables (host, protocol, webhook URL, timezone)

### Common Issues & Solutions
1. **DNS not propagating**: Script auto-checks DNS; manual check: `dig +short domain.com @8.8.8.8`
2. **SSL cert fails**: Ensure DNS resolves before Caddy starts; check rate limits
3. **Resource exists errors**: Use `cleanup.sh` or check with `gcloud compute instances list`
4. **SSH restricted**: See SECURITY.md for restricting SSH to specific IPs

### Development Conventions
- All variables quoted for safety
- Functions defined at top of script (after variable declarations)
- Clear section comments with `# ---`
- Interactive prompts with validation
- Informative user feedback throughout execution
