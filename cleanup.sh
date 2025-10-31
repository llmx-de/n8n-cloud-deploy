#!/bin/bash

# This script removes all resources created by provision-cloud.sh

# Exit on error
set -e

echo "========================================="
echo "n8n Cloud Deployment Cleanup"
echo "========================================="
echo ""
echo "This script will DELETE the following resources:"
echo "  - Compute Engine instance: n8n-instance"
echo "  - Firewall rule: allow-web-traffic"
echo "  - Static IP address: n8n-static-ip"
echo ""
echo "⚠️  WARNING: This action cannot be undone!"
echo "⚠️  All data on the n8n instance will be permanently lost!"
echo ""

read -p "Are you sure you want to proceed? (yes/no): " confirmation

if [ "$confirmation" != "yes" ]; then
    echo "Cleanup cancelled."
    exit 0
fi

# Project Selection
echo "Fetching your GCP projects..."
PROJECTS=$(gcloud projects list --format="value(projectId)" 2>/dev/null)

if [ -z "$PROJECTS" ]; then
    echo "No projects found or error fetching projects."
    read -p "Enter your GCP Project ID manually: " PROJECT_ID
else
    PROJECT_ARRAY=($PROJECTS)
    if [ ${#PROJECT_ARRAY[@]} -eq 1 ]; then
        PROJECT_ID="${PROJECT_ARRAY[0]}"
        echo "Using project: $PROJECT_ID"
    else
        echo ""
        echo "Available GCP Projects:"
        select PROJECT_ID in "${PROJECT_ARRAY[@]}"; do
            if [ -n "$PROJECT_ID" ]; then
                break
            else
                echo "Invalid selection. Please try again."
            fi
        done
    fi
fi

# Set project first to ensure subsequent commands work
gcloud config set project "$PROJECT_ID" --quiet

# Try to auto-detect region and zone from existing instance
echo ""
echo "Looking for n8n-instance to auto-detect region/zone..."
INSTANCE_INFO=$(gcloud compute instances list --filter="name=n8n-instance" --format="value(zone)" 2>/dev/null | head -n1)

if [ -n "$INSTANCE_INFO" ]; then
    ZONE="$INSTANCE_INFO"
    REGION="${ZONE%-*}"
    echo "Found instance in zone: $ZONE"
    echo "Using region: $REGION"
else
    echo "Could not auto-detect. Please select manually."

    # Region Selection
    echo ""
    echo "Fetching available GCP regions..."
    REGIONS=$(gcloud compute regions list --format="value(name)" 2>/dev/null | sort)

    if [ -z "$REGIONS" ]; then
        echo "Error fetching regions."
        read -p "Enter the GCP Region manually (e.g., us-central1): " REGION
    else
        REGION_ARRAY=($REGIONS)
        echo ""
        echo "Select a GCP Region:"
        select REGION in "${REGION_ARRAY[@]}"; do
            if [ -n "$REGION" ]; then
                break
            else
                echo "Invalid selection. Please try again."
            fi
        done
    fi

    # Zone Selection
    echo ""
    echo "Fetching available zones in $REGION..."
    ZONES=$(gcloud compute zones list --filter="region:$REGION" --format="value(name)" 2>/dev/null | sort)

    if [ -z "$ZONES" ]; then
        echo "Error fetching zones for region $REGION."
        read -p "Enter the GCP Zone manually (e.g., $REGION-a): " ZONE
    else
        ZONE_ARRAY=($ZONES)
        echo ""
        echo "Select a Zone in $REGION:"
        select ZONE in "${ZONE_ARRAY[@]}"; do
            if [ -n "$ZONE" ]; then
                break
            else
                echo "Invalid selection. Please try again."
            fi
        done
    fi
fi

INSTANCE_NAME="n8n-instance"
STATIC_IP_NAME="n8n-static-ip"
FIREWALL_RULE_NAME="allow-web-traffic"

# Configure gcloud
echo ""
echo "Configuring gcloud CLI..."
gcloud config set compute/region "$REGION" --quiet
gcloud config set compute/zone "$ZONE" --quiet

# Detect existing resources
echo ""
echo "Detecting existing resources..."
echo ""

INSTANCE_EXISTS=false
FIREWALL_EXISTS=false
IP_EXISTS=false
STATIC_IP=""

if gcloud compute instances describe "$INSTANCE_NAME" --zone="$ZONE" &>/dev/null; then
    INSTANCE_EXISTS=true
    INSTANCE_INFO=$(gcloud compute instances describe "$INSTANCE_NAME" --zone="$ZONE" --format="value(machineType,networkInterfaces[0].accessConfigs[0].natIP)")
    MACHINE_TYPE=$(echo "$INSTANCE_INFO" | awk '{print $1}' | awk -F'/' '{print $NF}')
    INSTANCE_IP=$(echo "$INSTANCE_INFO" | awk '{print $2}')
    echo "✓ Found instance: $INSTANCE_NAME"
    echo "  Machine Type: $MACHINE_TYPE"
    echo "  External IP: $INSTANCE_IP"
else
    echo "✗ Instance '$INSTANCE_NAME' not found"
fi

echo ""
if gcloud compute firewall-rules describe "$FIREWALL_RULE_NAME" &>/dev/null; then
    FIREWALL_EXISTS=true
    echo "✓ Found firewall rule: $FIREWALL_RULE_NAME"
else
    echo "✗ Firewall rule '$FIREWALL_RULE_NAME' not found"
fi

echo ""
if gcloud compute addresses describe "$STATIC_IP_NAME" --region="$REGION" &>/dev/null; then
    IP_EXISTS=true
    STATIC_IP=$(gcloud compute addresses describe "$STATIC_IP_NAME" --region="$REGION" --format='get(address)')
    echo "✓ Found static IP: $STATIC_IP_NAME ($STATIC_IP)"
else
    echo "✗ Static IP '$STATIC_IP_NAME' not found"
fi

# Check if any resources exist
if [ "$INSTANCE_EXISTS" = false ] && [ "$FIREWALL_EXISTS" = false ] && [ "$IP_EXISTS" = false ]; then
    echo ""
    echo "No n8n deployment resources found. Nothing to clean up."
    exit 0
fi

# Ask user what to delete
echo ""
echo "========================================="
echo "Select resources to DELETE:"
echo "========================================="
echo ""

DELETE_INSTANCE="n"
DELETE_FIREWALL="n"
DELETE_IP="n"

if [ "$INSTANCE_EXISTS" = true ]; then
    read -p "Delete Compute Engine instance '$INSTANCE_NAME'? (y/N): " DELETE_INSTANCE
fi

if [ "$FIREWALL_EXISTS" = true ]; then
    read -p "Delete firewall rule '$FIREWALL_RULE_NAME'? (y/N): " DELETE_FIREWALL
fi

if [ "$IP_EXISTS" = true ]; then
    echo ""
    echo "⚠️  Note: If you keep the static IP, you can reuse it for future deployments."
    echo "   However, you will be charged ~$7/month for unused static IPs."
    read -p "Delete static IP '$STATIC_IP_NAME' ($STATIC_IP)? (y/N): " DELETE_IP
fi

# Confirm selections
echo ""
echo "========================================="
echo "Deletion Summary:"
echo "========================================="

WILL_DELETE_SOMETHING=false

if [ "$DELETE_INSTANCE" = "y" ] || [ "$DELETE_INSTANCE" = "Y" ]; then
    echo "✓ WILL DELETE: Instance '$INSTANCE_NAME'"
    WILL_DELETE_SOMETHING=true
else
    echo "○ WILL KEEP: Instance '$INSTANCE_NAME'"
fi

if [ "$DELETE_FIREWALL" = "y" ] || [ "$DELETE_FIREWALL" = "Y" ]; then
    echo "✓ WILL DELETE: Firewall rule '$FIREWALL_RULE_NAME'"
    WILL_DELETE_SOMETHING=true
else
    echo "○ WILL KEEP: Firewall rule '$FIREWALL_RULE_NAME'"
fi

if [ "$DELETE_IP" = "y" ] || [ "$DELETE_IP" = "Y" ]; then
    echo "✓ WILL DELETE: Static IP '$STATIC_IP_NAME'"
    WILL_DELETE_SOMETHING=true
else
    echo "○ WILL KEEP: Static IP '$STATIC_IP_NAME'"
fi

echo "========================================="

if [ "$WILL_DELETE_SOMETHING" = false ]; then
    echo ""
    echo "No resources selected for deletion. Exiting."
    exit 0
fi

echo ""
read -p "Proceed with deletion? (yes/no): " FINAL_CONFIRM

if [ "$FINAL_CONFIRM" != "yes" ]; then
    echo "Cleanup cancelled."
    exit 0
fi

# Perform deletions
echo ""
echo "Starting cleanup..."

if [ "$DELETE_INSTANCE" = "y" ] || [ "$DELETE_INSTANCE" = "Y" ]; then
    echo ""
    echo "Deleting Compute Engine instance '$INSTANCE_NAME'..."
    gcloud compute instances delete "$INSTANCE_NAME" --zone="$ZONE" --quiet
    echo "✓ Instance deleted"
fi

if [ "$DELETE_FIREWALL" = "y" ] || [ "$DELETE_FIREWALL" = "Y" ]; then
    echo ""
    echo "Deleting firewall rule '$FIREWALL_RULE_NAME'..."
    gcloud compute firewall-rules delete "$FIREWALL_RULE_NAME" --quiet
    echo "✓ Firewall rule deleted"
fi

if [ "$DELETE_IP" = "y" ] || [ "$DELETE_IP" = "Y" ]; then
    echo ""
    echo "Deleting static IP address '$STATIC_IP_NAME'..."
    gcloud compute addresses delete "$STATIC_IP_NAME" --region="$REGION" --quiet
    echo "✓ Static IP address deleted"
fi

echo ""
echo "========================================="
echo "Cleanup complete!"
echo "========================================="
echo ""

# Show what remains
if [ "$DELETE_IP" != "y" ] && [ "$DELETE_IP" != "Y" ] && [ "$IP_EXISTS" = true ]; then
    echo "⚠️  Reminder: Static IP '$STATIC_IP_NAME' ($STATIC_IP) is still reserved."
    echo "   You will be charged ~$7/month until it's attached to a new instance."
    echo "   To delete it later: gcloud compute addresses delete $STATIC_IP_NAME --region=$REGION"
    echo ""
fi

if [ "$DELETE_FIREWALL" != "y" ] && [ "$DELETE_FIREWALL" != "Y" ] && [ "$FIREWALL_EXISTS" = true ]; then
    echo "ℹ️  Firewall rule '$FIREWALL_RULE_NAME' remains active."
    echo ""
fi

if [ "$DELETE_IP" = "y" ] || [ "$DELETE_IP" = "Y" ]; then
    echo "Don't forget to remove the DNS A record for your domain."
    echo ""
fi
