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

wait_for_http() {
  local name="$1" url="$2" timeout="${3:-300}" elapsed=0

  echo "Waiting for ${name} at ${url} ..."
  until curl -fsS -o /dev/null "${url}" 2>/dev/null; do
    if [ "${elapsed}" -ge "${timeout}" ]; then
      echo "${name} did not become ready within ${timeout}s" >&2
      docker logs --tail 100 "${name}" || true
      return 1
    fi
    sleep 5
    elapsed=$((elapsed + 5))
  done
  echo "${name} is ready"
}

wait_for_sonarqube() {
  local timeout="${1:-600}" elapsed=0

  echo "Waiting for SonarQube to report status UP ..."
  until curl -fsS "http://localhost:9000/api/system/status" 2>/dev/null | grep -q '"status":"UP"'; do
    if [ "${elapsed}" -ge "${timeout}" ]; then
      echo "SonarQube did not report UP within ${timeout}s" >&2
      docker logs --tail 100 sonarqube || true
      return 1
    fi
    sleep 10
    elapsed=$((elapsed + 10))
  done
  echo "SonarQube is ready"
}

# SonarQube/Elasticsearch requires a higher vm.max_map_count on Linux
sudo sysctl -w vm.max_map_count=262144
echo 'vm.max_map_count=262144' | sudo tee /etc/sysctl.d/99-sonarqube.conf > /dev/null

# Install Nexus (as a container)
docker run -d --name nexus --restart unless-stopped -p 8081:8081 sonatype/nexus3

# Install SonarQube (as a container)
docker run -d --name sonarqube --restart unless-stopped -p 9000:9000 sonarqube:community

wait_for_http nexus "http://localhost:8081/service/rest/v1/status" 300
wait_for_sonarqube 600
echo "Nexus and SonarQube are ready"

