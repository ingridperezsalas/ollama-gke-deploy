#!/bin/bash

set -euo pipefail

CLUSTER_NAME="gke-ollama-final"
ZONE="us-west1-a"
PROJECT_ID=$(gcloud config get-value project)
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${RED}--- STARTING INFRASTRUCTURE TEARDOWN ---${NC}"

# 1. DELETE CLUSTER
echo ""
echo -e "${YELLOW}[1/2] Verifying and deleting GKE Cluster...${NC}"

if gcloud container clusters list --filter="name:$CLUSTER_NAME" --zone "$ZONE" | grep -q "$CLUSTER_NAME"; then
    echo "Cluster found. Initiating deletion (this takes a few minutes)..."
    gcloud container clusters delete "$CLUSTER_NAME" \
        --zone "$ZONE" \
        --project "$PROJECT_ID" \
        --quiet
    echo -e "${GREEN}Cluster deleted successfully.${NC}"
else
    echo "Cluster does not exist (already deleted)."
fi

# 2. DELETE PVCs
echo ""
echo -e "${YELLOW}[2/2] Searching for and deleting Orphaned Disks (PVCs)...${NC}"
DISKS=$(gcloud compute disks list \
    --project "$PROJECT_ID" \
    --filter="zone:($ZONE) AND name~^pvc-" \
    --format="value(name)")

if [ -n "$DISKS" ]; then
    echo -e "${RED}Attention! The following remnant disks were found:${NC}"
    echo "$DISKS"
    echo "Deleting disks..."
    
    # Convert disk list to arguments for the delete command
    # xargs helps pass the clean list to the command
    echo "$DISKS" | xargs gcloud compute disks delete \
        --zone "$ZONE" \
        --project "$PROJECT_ID" \
        --quiet
        
    echo -e "${GREEN}Disks deleted. No trace left.${NC}"
else
    echo -e "${GREEN}No orphaned disks found. Clean environment.${NC}"
fi

echo ""
echo -e "${GREEN}--- TEARDOWN COMPLETED (Costs stopped) ---${NC}"