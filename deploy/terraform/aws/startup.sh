#!/usr/bin/env bash
# AWS first-boot script: ensure Docker/GPU runtime, then pull+run CarbonForge from GCP Artifact Registry.
set -euo pipefail
exec > /var/log/carbonforge-startup.log 2>&1

echo "=== CarbonForge AWS GPU VM startup $$(date -Is) ==="

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y curl jq

if [ "${install_docker}" = "true" ]; then
  if ! command -v docker >/dev/null 2>&1; then
    apt-get install -y docker.io docker-compose-v2
    systemctl enable --now docker
  fi

  if ! dpkg -s nvidia-container-toolkit >/dev/null 2>&1; then
    curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey \
      | gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
    curl -fsSL https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list \
      | sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' \
      > /etc/apt/sources.list.d/nvidia-container-toolkit.list
    apt-get update
    apt-get install -y nvidia-container-toolkit
    nvidia-ctk runtime configure --runtime=docker
    systemctl restart docker
  fi

  usermod -aG docker ${ssh_user} || true
fi

if command -v nvidia-smi >/dev/null 2>&1; then
  echo "GPU detected:"
  nvidia-smi -L || nvidia-smi
else
  echo "WARNING: nvidia-smi not found. Use a Deep Learning AMI or install drivers."
fi

if [ "${deploy_container}" = "true" ]; then
  if ! command -v docker >/dev/null 2>&1; then
    echo "ERROR: deploy_container requires Docker (set install_docker = true)"
    exit 1
  fi

  echo "=== deploying ${container_image} ==="
  mkdir -p /opt/carbonforge
  license_dir="$(dirname "${license_path}")"
  mkdir -p "$license_dir"

  # License + token are base64-encoded by Terraform to avoid shell escaping issues.
  echo "${license_b64}" | base64 -d > "${license_path}"
  chmod 600 "${license_path}"

  ar_host="${registry_host}"
  echo "${gcp_token_b64}" | base64 -d | docker login -u oauth2accesstoken --password-stdin "$ar_host"

  cat > /opt/carbonforge/docker-compose.yml <<EOF
services:
  carbonforge:
    image: ${container_image}
    environment:
      CF_SCHEDULER: ${cf_scheduler}
      CF_VLLM_MODEL: ${cf_vllm_model}
    ports:
      - "8000:8000"
    volumes:
      - ${license_path}:/etc/carbonforge/license.key:ro
      - hf-cache:/root/.cache/huggingface
      - carbonforge-logs:/var/log/carbonforge
    gpus: all

volumes:
  hf-cache:
  carbonforge-logs:
EOF

  docker compose -f /opt/carbonforge/docker-compose.yml pull
  docker compose -f /opt/carbonforge/docker-compose.yml up -d
  echo "Container started: ${container_image}"
fi

echo "=== startup complete $$(date -Is) ==="
