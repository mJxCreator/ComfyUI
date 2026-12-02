#!/usr/bin/env bash
# 按指定版本更新（拉取镜像并重建容器，数据不受影响）
# 用法：bash scripts/update.sh v1.1.0
set -euo pipefail
cd "$(dirname "$0")/.."

TAG="${1:-}"
if [ -z "${TAG}" ]; then
  echo "用法：bash scripts/update.sh <tag>，例如 v1.1.0" >&2
  exit 1
fi

[ -f .env ] || cp .env.example .env
sed -i "s/^COMFYUI_TAG=.*/COMFYUI_TAG=${TAG}/" .env

docker compose pull
docker compose up -d
echo "==> 已更新到 ${TAG}"
docker compose ps
