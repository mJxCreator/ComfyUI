#!/bin/sh
set -e

# 允许通过挂载的配置文件扩展模型路径；文件不存在时 ComfyUI 会忽略
if [ ! -f /opt/ComfyUI/extra_model_paths.yaml ]; then
  echo "[entrypoint] extra_model_paths.yaml 不存在，使用默认模型目录"
fi

exec python /opt/ComfyUI/main.py "$@"
