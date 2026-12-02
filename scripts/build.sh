#!/usr/bin/env bash
# 构建个人 ComfyUI 镜像
# 用法：bash scripts/build.sh [tag]  默认 tag 取 .env 中的 COMFYUI_TAG
set -euo pipefail
cd "$(dirname "$0")/.."

if [ -f .env ]; then set -a; . ./.env; set +a; fi

IMAGE="${COMFYUI_IMAGE:-ghcr.io/mjxcreator/comfyui}"
TAG="${1:-${COMFYUI_TAG:-v1.0.0}}"

echo "==> 构建 ${IMAGE}:${TAG}"
docker build -t "${IMAGE}:${TAG}" .
echo "==> 完成：${IMAGE}:${TAG}"
docker images "${IMAGE}" --format 'table {{.Repository}}\t{{.Tag}}\t{{.ID}}\t{{.Size}}\t{{.CreatedSince}}'
