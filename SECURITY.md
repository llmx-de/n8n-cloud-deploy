# Security Policy

## Security Best Practices

### 1. Restrict SSH Access

By default, the deployment script opens SSH (port 22) to the entire internet (`0.0.0.0/0`). For better security, you should restrict SSH access to your IP address only.

**After deployment, update the firewall rule:**

```bash
# Get your current IP address
MY_IP=$(curl -s ifconfig.me)

# Update the firewall rule to restrict SSH to your IP
gcloud compute firewall-rules update allow-web-traffic \
    --allow tcp:80,tcp:443 \
    --source-ranges=0.0.0.0/0

# Create a separate rule for SSH
gcloud compute firewall-rules create allow-ssh-from-my-ip \
    --allow tcp:22 \
    --source-ranges=$MY_IP/32 \
    --target-tags=n8n-web
```

### 2. Secure Your n8n Instance

**Set a Strong Admin Password:**
- When you first access your n8n instance, you'll be prompted to create an admin account
- Use a strong, unique password (minimum 12 characters with mixed case, numbers, and symbols)
- Consider using a password manager

**Enable Multi-Factor Authentication (MFA):**
- If available in your n8n version, enable MFA for additional security

**Limit User Access:**
- Only create accounts for users who need access
- Review and remove unused accounts regularly

### 3. Keep Software Updated

**Update n8n regularly:**
```bash
cd /opt/n8n
docker compose pull n8n
docker compose up -d --force-recreate n8n
```

**Update the VM system:**
```bash
sudo apt-get update && sudo apt-get upgrade -y
```

### 4. Regular Backups

- Follow the backup procedures in README.md
- Store backups in a secure, off-site location (e.g., Google Cloud Storage)
- Test restoration procedures periodically
- Consider automating backups with a cron job

### 5. Monitor Your Instance

**Review logs regularly:**
```bash
# Check n8n logs for suspicious activity
docker compose logs n8n | grep -i "failed\|error\|unauthorized"

# Check Caddy logs for unusual access patterns
docker compose logs caddy
```

**Set up monitoring:**
- Enable GCP monitoring for your instance
- Set up alerts for unusual CPU/memory usage
- Monitor disk space usage

### 6. Network Security

**Use HTTPS only:**
- Caddy automatically provides HTTPS via Let's Encrypt
- Never disable HTTPS or accept invalid certificates
- Ensure your DNS A record points to the correct IP

**Webhook Security:**
- Use webhook authentication when possible
- Validate webhook sources
- Avoid exposing sensitive data in webhook URLs

### 7. Data Protection

**Sensitive Credentials:**
- Use n8n's credential encryption features
- Never commit `.env` files or credentials to version control
- Rotate credentials regularly

**Environment Variables:**
- Review the `.env` file in `/opt/n8n/`
- Add any additional security-related environment variables as needed

### 8. GCP Project Security

**IAM Best Practices:**
- Use least-privilege access for service accounts
- Enable audit logging for your GCP project
- Review IAM permissions regularly

**Billing Alerts:**
- Set up billing alerts to detect unusual activity
- Monitor resource usage in GCP Console

## Reporting a Vulnerability

If you discover a security vulnerability in this deployment tool, please report it by:

1. **Do NOT** open a public GitHub issue
2. Contact the repository maintainers privately
3. Include:
   - Description of the vulnerability
   - Steps to reproduce
   - Potential impact
   - Suggested fix (if any)

We will respond as quickly as possible and work to address the issue.

## Security Checklist

After deploying your n8n instance, complete this checklist:

- [ ] Restricted SSH access to your IP address only
- [ ] Created a strong admin password for n8n
- [ ] Enabled MFA (if available)
- [ ] Set up regular automated backups
- [ ] Tested backup restoration procedure
- [ ] Configured GCP monitoring and alerts
- [ ] Reviewed and understood firewall rules
- [ ] Updated all software to latest versions
- [ ] Set up billing alerts in GCP
- [ ] Documented your security procedures

## Additional Resources

- [n8n Security Documentation](https://docs.n8n.io/hosting/security/)
- [GCP Security Best Practices](https://cloud.google.com/security/best-practices)
- [OWASP Top 10](https://owasp.org/www-project-top-ten/)
