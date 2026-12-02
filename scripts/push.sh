#!/usr/bin/env bash
# 推送个人镜像到 GHCR
# 前置：已执行 docker login ghcr.io（Token 需 write:packages 权限）
# 用法：bash scripts/push.sh [tag]
set -euo pipefail
cd "$(dirname "$0")/.."

if [ -f .env ]; then set -a; . ./.env; set +a; fi

IMAGE="${COMFYUI_IMAGE:-ghcr.io/mjxcreator/comfyui}"
TAG="${1:-${COMFYUI_TAG:-v1.0.0}}"

echo "==> 推送 ${IMAGE}:${TAG}"
docker push "${IMAGE}:${TAG}"

if [[ "${TAG}" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "==> 标记并推送 latest"
  docker tag "${IMAGE}:${TAG}" "${IMAGE}:latest"
  docker push "${IMAGE}:latest"
fi

echo "==> 记录 digest"
docker inspect --format '{{index .RepoDigests 0}}' "${IMAGE}:${TAG}" || true
