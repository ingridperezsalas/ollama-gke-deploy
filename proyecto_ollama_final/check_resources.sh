#!/bin/bash

echo "Google Cloud Resource Report - Region us-west1-a"

echo "1. CHECKING CLUSTERS (GKE)"
gcloud container clusters list --zone us-west1-a

echo " "
echo "2. CHECKING STORAGE (Disks)"
gcloud compute disks list --filter="zone:us-west1-a"

echo " "
echo "3. CHECKING NETWORK (Public IPs)"
gcloud compute addresses list --filter="region:us-west1"

echo " "
echo "--- End of GC resource report ---"