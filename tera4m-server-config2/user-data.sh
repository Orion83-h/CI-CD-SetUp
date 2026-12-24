#!/bin/bash
exec > >(tee -a /var/log/user-data.log) 2>&1

# Install Docker
# Ref: https://docs.docker.com/engine/install/ubuntu/#install-using-the-repository
apt-get update -y
apt-get install -y ca-certificates curl
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | tee /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
apt-get update -y
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
usermod -aG docker ubuntu
systemctl enable --now docker

# Install Gitleaks (not in Ubuntu repos - install binary from GitHub)
# Ref: https://github.com/gitleaks/gitleaks#installing
curl -sSfL https://github.com/gitleaks/gitleaks/releases/download/v8.28.0/gitleaks_8.28.0_linux_x64.tar.gz | tar -xz -C /usr/local/bin gitleaks

# Install jq
apt-get install -y jq

# Install AWS CLI
# Ref: https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html
apt-get install -y unzip
curl 'https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip' -o 'awscliv2.zip'
unzip awscliv2.zip
./aws/install

# Install Minikube
# Ref: https://minikube.sigs.k8s.io/docs/start/
curl -Lo minikube https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
chmod +x minikube
mv minikube /usr/local/bin/
minikube start --driver=docker --memory=2560 --cpus=2
minikube version

# Install Hadolint
# Ref: https://github.com/hadolint/hadolint#installation
wget -O /usr/local/bin/hadolint https://github.com/hadolint/hadolint/releases/latest/download/hadolint-Linux-x86_64
chmod +x /usr/local/bin/hadolint
hadolint --version

# Install Trivy
# Ref: https://aquasecurity.github.io/trivy/latest/getting-started/installation/
apt-get install -y wget apt-transport-https gnupg
wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key | gpg --dearmor | tee /usr/share/keyrings/trivy.gpg > /dev/null
echo 'deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb generic main' | tee -a /etc/apt/sources.list.d/trivy.list
apt-get update -y
apt-get install -y trivy

# Install Kubectl
# Ref: https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/
curl -LO https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl
install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
kubectl version --client

# Install Argo CD
# install ArgoCD CLI
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl rollout status deployment/argocd-server -n argocd --timeout=300s
kubectl get services -n argocd
nohup kubectl port-forward svc/argocd-server -n argocd --address 0.0.0.0 8080:443 > /dev/null 2>&1 &
argocd_password=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)
curl -sSL -o /usr/local/bin/argocd https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
chmod +x /usr/local/bin/argocd

# Install ArgoCD Image Updater
# Ref: https://github.com/argoproj/argo-cd-image-updater
curl -sSL -o /usr/local/bin/argocd-image-updater https://github.com/argoproj-labs/argocd-image-updater/releases/download/v0.15.2/argocd-image-updater-linux_amd64
chmod +x /usr/local/bin/argocd-image-updater
argocd-image-updater version

# Install openjdk-25-jre
# Ref: https://packages.ubuntu.com/noble/openjdk-25-jre
apt update -y
apt install -y fontconfig openjdk-25-jre
java -version

# Install Jenkins
# Ref: https://www.jenkins.io/doc/book/installing/linux/#debianubuntu
wget -O /etc/apt/keyrings/jenkins-keyring.asc https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key
echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" | tee /etc/apt/sources.list.d/jenkins.list > /dev/null
apt update -y
apt install -y jenkins
systemctl enable jenkins
usermod -aG docker jenkins

# Change Jenkins default port to 8082 (unit file carries JENKINS_PORT env directly)
sed -i -e 's/JENKINS_PORT=8080/JENKINS_PORT=8082/' /usr/lib/systemd/system/jenkins.service
systemctl daemon-reload
systemctl reset-failed jenkins || true
systemctl restart jenkins
sleep 10
systemctl is-active jenkins
ss -ltn | grep 8082 || true

# Seed Jenkins git cache with a mirror clone of the demo repo
mkdir -p /var/lib/jenkins/git-cache
chown -R jenkins:jenkins /var/lib/jenkins/git-cache
chmod -R 755 /var/lib/jenkins/git-cache
sudo -u jenkins git clone --mirror \
    https://github.com/samueldison/CI-Buid-Demo.git \
    /var/lib/jenkins/git-cache/CI-Buid-Demo.git
sudo -u jenkins git -C /var/lib/jenkins/git-cache/CI-Buid-Demo.git rev-parse --is-bare-repository

# Keep the mirror fresh so Jenkins' --reference clone stays fast
cat > /etc/cron.d/jenkins-git-cache <<'CRON'
*/15 * * * * jenkins git -C /var/lib/jenkins/git-cache/CI-Buid-Demo.git fetch --prune
CRON
chmod 644 /etc/cron.d/jenkins-git-cache

# Get Jenkins initial login password
ip=$(curl -s ifconfig.me)
pass=$(cat /var/lib/jenkins/secrets/initialAdminPassword)

# Output
echo "Access Jenkins Server here --> http://$ip:8082"
echo "Jenkins Initial Password: $pass"
echo "ArgoCD Password: $argocd_password"
echo "user-data provisioning complete"