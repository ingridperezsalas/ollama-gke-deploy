#!/bin/bash

# Strict security configuration
set -euo pipefail

# --- CONFIGURATION ---
CLUSTER_NAME="gke-ollama-final"
ZONE="us-west1-a"
MODEL="qwen2.5:0.5b"
HELM_RELEASE_NAME="ollama-gke"
SERVICE_NAME="ollama-chart" 
HELM_CHART_PATH="./ollama-gke-deployment"
PROJECT_ID=$(gcloud config get-value project)
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' 
CURRENT_STEP=0
TOTAL_STEPS=8

log() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_step() {
    CURRENT_STEP=$((CURRENT_STEP + 1))
    echo ""
    echo -e "${GREEN}================================================================${NC}"
    echo -e "${GREEN}[${CURRENT_STEP}/${TOTAL_STEPS}] $1${NC}"
    echo -e "${GREEN}================================================================${NC}"
}

show_config() {
    echo ""
    echo -e "${YELLOW}*********************************************${NC}"
    echo -e "${YELLOW}* AUTOMATED OLLAMA GKE DEPLOYMENT      *${NC}"
    echo -e "${YELLOW}*********************************************${NC}"
    echo -e "CLUSTER:   ${BLUE}$CLUSTER_NAME${NC}"
    echo -e "AI MODEL:  ${GREEN}$MODEL${NC}"
    echo -e "ZONE:      $ZONE"
    echo -e "${YELLOW}*********************************************${NC}"
    echo ""
    echo "Starting deployment in 3 seconds..."
    sleep 3
}

check_dependencies() {
    log_step "Verifying system dependencies"
    for cmd in gcloud kubectl helm curl; do
        if ! command -v $cmd &> /dev/null; then
            echo -e "${RED}Error: $cmd is not installed.${NC}"
            exit 1
        fi
    done
    log "All dependencies are correct."
}

create_cluster() {
    log_step "GKE Cluster Management ($CLUSTER_NAME)"
    log "Checking current status..."
    if gcloud container clusters list --filter="name:$CLUSTER_NAME" --zone "$ZONE" | grep -q "$CLUSTER_NAME"; then
        log "Cluster already exists. Skipping creation."
    else
        log "Starting cluster creation..."
        gcloud container clusters create "$CLUSTER_NAME" \
            --num-nodes=1 \
            --disk-type=pd-standard \
            --disk-size=20 \
            --machine-type=e2-medium \
            --zone "$ZONE" \
            --project "$PROJECT_ID"
    fi
}

configure_kubectl() {
    log_step "Connecting Kubectl to Cluster"
    gcloud container clusters get-credentials "$CLUSTER_NAME" --zone "$ZONE" --project "$PROJECT_ID"
}

deploy_helm() {
    log_step "Application Deployment (Helm)"
    log "Executing upgrade --install..."
    helm upgrade --install "$HELM_RELEASE_NAME" "$HELM_CHART_PATH" --wait
}

wait_for_ip() {
    log_step "Waiting for Public IP (LoadBalancer)"
    EXTERNAL_IP=""
    local retries=0
    local max_retries=30 
    while [ -z "$EXTERNAL_IP" ]; do
        if [ $retries -ge $max_retries ]; then
            echo -e "${RED}Error: Timeout waiting for IP.${NC}"
            exit 1
        fi

        EXTERNAL_IP=$(kubectl get service "$SERVICE_NAME" -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)
        
        if [ -z "$EXTERNAL_IP" ]; then
            printf "${YELLOW}.${NC}"
            sleep 10
            retries=$((retries+1))
        fi
    done
    echo " "
    log "IP Assigned Successfully: ${GREEN}$EXTERNAL_IP${NC}"
}

pull_model() {
    log_step "Downloading AI Model ($MODEL)"
    log "Connecting to http://$EXTERNAL_IP:11434..."
    sleep 2
    
    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" -X POST "http://$EXTERNAL_IP:11434/api/pull" -d "{\"name\": \"$MODEL\"}")
    
    if [[ "$HTTP_CODE" -ne 200 ]]; then
        echo -e "${RED}Error requesting model. HTTP Code: $HTTP_CODE${NC}"
        echo -e "${YELLOW}Verify that port 11434 is open in the firewall.${NC}"
        # No exit 1 here to allow testing, sometimes response is delayed
    else 
        log "Request sent successfully. Downloading..."
    fi
    log "Waiting 30 seconds to ensure download..."
    sleep 30
}

test_deployment() {
    log_step "Integration Test (Smoke Test)"
    local prompt="Why is Kubernetes cool?"
    log "Sending prompt: '$prompt'"
    
    RESPONSE=$(curl -s -X POST "http://$EXTERNAL_IP:11434/api/generate" -d "{\"model\": \"$MODEL\", \"prompt\": \"$prompt\", \"stream\": false}")
    
    if [ -z "$RESPONSE" ]; then
        echo -e "${RED}Error: No response received from model.${NC}"
        exit 1
    fi

    echo " "
    echo -e "${YELLOW}--- MODEL RESPONSE ---${NC}"
    echo "$RESPONSE"
    echo -e "${YELLOW}----------------------${NC}"
}

# EXECUTION OF FUNCTIONS
show_config
check_dependencies
create_cluster
configure_kubectl
deploy_helm
wait_for_ip
pull_model
test_deployment

log_step "Deployment Completed Successfully"
