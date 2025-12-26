# 🚀 Ollama AI on Google Kubernetes Engine (GKE)

Automated deployment of a Large Language Model (Qwen 2.5) on GKE using Helm.

## 📂 Project Structure
* **deploy.sh**: Main automation script. Sets up GKE, installs Helm Chart, and deploys the AI.
* **teardown.sh**: Cleanup script. Deletes the cluster and persistent disks to stop costs.
* **check_resources.sh**: Utility to verify active Google Cloud resources.
* **ollama-gke-deployment/**: The Helm Chart configuration.

## ⚡ Quick Start

1. **Clone the repo:**
   ```bash
   git clone [https://github.com/TU_USUARIO/ollama-gke-deploy.git](https://github.com/TU_USUARIO/ollama-gke-deploy.git)
   cd ollama-gke-deploy 
