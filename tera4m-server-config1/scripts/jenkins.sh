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

# Install Gitleaks
sudo apt install gitleaks -y

# Install jq
sudo apt update
sudo apt install jq -y

# Install AWS CLI
# Ref: https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html
sudo apt install unzip -y
curl 'https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip' -o 'awscliv2.zip'
unzip awscliv2.zip
sudo ./aws/install

# Install Hadolint
# Ref: https://github.com/hadolint/hadolint#installation
sudo apt-get install -y wget
sudo wget -O /usr/local/bin/hadolint https://github.com/hadolint/hadolint/releases/latest/download/hadolint-Linux-x86_64
sudo chmod +x /usr/local/bin/hadolint
hadolint --version

# Install Trivy
# Ref: https://aquasecurity.github.io/trivy/v0.18.3/installation/
sudo apt-get install -y wget apt-transport-https gnupg
wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key | gpg --dearmor | sudo tee /usr/share/keyrings/trivy.gpg > /dev/null
echo 'deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb generic main' | sudo tee -a /etc/apt/sources.list.d/trivy.list
sudo apt-get update -y
sudo apt-get install trivy -y

# Install Kubectl
# Ref: https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/
curl -LO https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
k() { command kubectl "$@"; }
k version --client

# Install openjdk-25-jre
# Ref: https://packages.ubuntu.com/noble/openjdk-25-jre
sudo apt update -y
sudo apt install -y fontconfig openjdk-25-jre
java -version

# Install Jenkins
# Ref: https://www.jenkins.io/doc/book/installing/linux/#debianubuntu
sudo wget -O /etc/apt/keyrings/jenkins-keyring.asc https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key
echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" | sudo tee /etc/apt/sources.list.d/jenkins.list > /dev/null
sudo apt update -y
sudo apt install -y jenkins
sudo systemctl enable jenkins
sudo systemctl start jenkins

# Change Jenkins default port to 8082
sudo sed -i -e 's/Environment="JENKINS_PORT=[0-9]\+"/Environment="JENKINS_PORT=8082"/' /usr/lib/systemd/system/jenkins.service
sudo sed -i -e 's/^\s*#\s*AmbientCapabilities=CAP_NET_BIND_SERVICE/AmbientCapabilities=CAP_NET_BIND_SERVICE/' /usr/lib/systemd/system/jenkins.service
sudo systemctl daemon-reload
sudo systemctl restart jenkins
sudo apt-get install -y lsof
sudo lsof -i -n -P | grep jenkins
