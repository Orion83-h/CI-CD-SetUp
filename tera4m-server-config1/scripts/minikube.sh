#!/bin/bash
set -e

# Install Docker
# Ref: https://docs.docker.com/engine/install/ubuntu/#install-using-the-repository
sudo apt-get update -y
sudo apt-get install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo tee /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update -y
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo usermod -aG docker ubuntu
getent passwd jenkins >/dev/null && sudo usermod -aG docker jenkins || true
sudo systemctl start docker
sudo systemctl enable docker
sudo chmod 777 /var/run/docker.sock
docker --version

# Install Minikube
# Ref: https://minikube.sigs.k8s.io/docs/start/
curl -Lo minikube https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install -m 0755 minikube /usr/local/bin/minikube
minikube start --driver=docker
minikube version

# Install Kubectl
# Ref: https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/
curl -LO https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
k() { command kubectl "$@"; }
k version --client

# Install Helm
# Ref: https://helm.sh/docs/intro/install/
# Ref (for .tar.gz file): https://github.com/helm/helm/releases
wget https://get.helm.sh/helm-v4.2.3-linux-amd64.tar.gz
tar -zxvf helm-v4.2.3-linux-amd64.tar.gz
sudo mv linux-amd64/helm /usr/local/bin/helm
helm version

# Install ArgoCD & ArgoCD CLI
k create namespace argocd
k apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
k rollout status deployment/argocd-server -n argocd --timeout=120s
k get services -n argocd
nohup k port-forward svc/argocd-server -n argocd --address 0.0.0.0 8080:443 > /dev/null 2>&1 &
argocd_password=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)
ip=$(curl -s ifconfig.me)
sudo curl -sSL -o /usr/local/bin/argocd https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
sudo chmod +x /usr/local/bin/argocd

# Install ArgoCD Image Updater
# Ref: https://github.com/argoproj/argo-cd-image-updater
sudo curl -sSL -o /usr/local/bin/argocd-image-updater https://github.com/argoproj-labs/argocd-image-updater/releases/download/v0.15.2/argocd-image-updater-linux_amd64
sudo chmod +x /usr/local/bin/argocd-image-updater
sudo argocd-image-updater version
