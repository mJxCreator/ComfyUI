#!/usr/bin/env bash
# 启动 ComfyUI 容器
set -euo pipefail
cd "$(dirname "$0")/.."

[ -f .env ] || cp .env.example .env
set -a; . ./.env; set +a

docker compose up -d
echo "==> 容器状态"
docker compose ps
echo "==> 等待服务就绪"
for i in $(seq 1 30); do
  if curl -fsS --max-time 2 http://127.0.0.1:"${COMFYUI_PORT:-8188}"/system_stats >/dev/null 2>&1; then
    echo "==> ComfyUI 已就绪：http://127.0.0.1:${COMFYUI_PORT:-8188}"
    exit 0
  fi
  sleep 2
done
echo "==> 服务未在 60 秒内就绪，请查看日志：docker compose logs -f --tail=100" >&2
exit 1
