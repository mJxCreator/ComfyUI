#!/usr/bin/env bash
# 一键安装 ComfyUI 运行所需的 Docker 环境（Ubuntu 26.04）
# 用法：sudo bash bootstrap-docker.sh
# 影响范围：安装 docker.io / docker-compose-v2 / nvidia-container-toolkit，
#          写入 /etc/docker/daemon.json，重启 docker 服务，将 ubuntu 加入 docker 组。
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  echo "错误：请使用 sudo 运行本脚本" >&2
  exit 1
fi

echo "==> [1/6] apt-get update"
apt-get update

echo "==> [2/6] 安装 Docker Engine / Compose v2 / NVIDIA Container Toolkit"
DEBIAN_FRONTEND=noninteractive apt-get install -y \
  docker.io docker-compose-v2 nvidia-container-toolkit

echo "==> [3/6] 写入 /etc/docker/daemon.json（镜像加速 + 日志轮转）"
install -d -m 0755 /etc/docker
if [ -f /etc/docker/daemon.json ]; then
  cp -a /etc/docker/daemon.json "/etc/docker/daemon.json.bak.$(date +%Y%m%d%H%M%S)"
fi
cat > /etc/docker/daemon.json <<'EOF'
{
  "registry-mirrors": ["https://docker.m.daocloud.io"],
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "50m",
    "max-file": "3"
  },
  "live-restore": true
}
EOF

echo "==> [4/6] 配置 NVIDIA Container Runtime"
nvidia-ctk runtime configure --runtime=docker
systemctl enable docker
systemctl restart docker

echo "==> [6/7] 将 ubuntu 用户加入 docker 组"
usermod -aG docker ubuntu

echo "==> [7/7] 创建 /opt/comfyui 持久化目录"
mkdir -p /opt/comfyui/docker \
         /opt/comfyui/models/{checkpoints,diffusion_models,text_encoders,vae,loras,controlnet,upscale_models,clip_vision} \
         /opt/comfyui/custom_nodes \
         /opt/comfyui/workflows/{image,video,pixel_art,experimental} \
         /opt/comfyui/input \
         /opt/comfyui/output \
         /opt/comfyui/config \
         /opt/comfyui/user \
         /opt/comfyui/backups \
         /opt/comfyui/logs
chown -R ubuntu:ubuntu /opt/comfyui
chmod 755 /opt/comfyui

echo "==> 校验"
sleep 2
docker --version
docker compose version
echo "--- runtimes ---"
docker info --format '{{json .Runtimes}}'
echo "--- daemon.json ---"
cat /etc/docker/daemon.json
echo "--- GPU ---"
nvidia-smi -L

echo
echo "完成。当前终端需要重新登录（或使用 newgrp docker）后才能免 sudo 使用 docker。"
