#!/usr/bin/env bash
# 停止 ComfyUI 容器（不删除数据卷和宿主机数据）
set -euo pipefail
cd "$(dirname "$0")/.."

docker compose down
echo "==> 已停止（数据保留在 /opt/comfyui）"
