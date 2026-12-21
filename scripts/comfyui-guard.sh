#!/usr/bin/env bash
# ComfyUI 守护脚本：空闲释放显存 + 服务无响应自动重启 + 显存泄漏预警
# 由 comfyui-guard.timer 定时触发（默认每 5 分钟）
set -uo pipefail

HOST="${COMFY_HOST:-http://127.0.0.1:8188}"
CONTAINER="${COMFY_CONTAINER:-comfyui}"
STATE_DIR="${COMFY_STATE_DIR:-/opt/comfyui/state}"
LOG="${COMFY_LOG:-/opt/comfyui/logs/guard.log}"
IDLE_SECONDS="${IDLE_SECONDS:-600}"

mkdir -p "$STATE_DIR" "$(dirname "$LOG")"
now=$(date +%s)
log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >>"$LOG"; }
json_len() { python3 -c "import sys,json;d=json.load(sys.stdin);print(len(d.get('$1',[])))" 2>/dev/null || echo 0; }
gpu_used() { nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits -i 0 2>/dev/null | head -1 | tr -d ' '; }

# 1) 健康检查：连续 3 次无响应则重启容器
if ! curl -fsS -m 8 "$HOST/system_stats" >/dev/null 2>&1; then
  c=$(( $(cat "$STATE_DIR/health_fail" 2>/dev/null || echo 0) + 1 ))
  echo "$c" > "$STATE_DIR/health_fail"
  log "健康检查失败（连续 $c 次）"
  if [ "$c" -ge 3 ]; then
    log "连续 3 次无响应，重启容器 $CONTAINER"
    docker restart "$CONTAINER" >>"$LOG" 2>&1 || log "docker restart 失败"
    echo 0 > "$STATE_DIR/health_fail"
  fi
  exit 0
fi
echo 0 > "$STATE_DIR/health_fail"

# 2) 队列繁忙时只更新忙碌时间戳
q=$(curl -fsS -m 8 "$HOST/queue" 2>/dev/null || echo '{}')
running=$(printf '%s' "$q" | json_len queue_running)
pending=$(printf '%s' "$q" | json_len queue_pending)
if [ "$running" -gt 0 ] || [ "$pending" -gt 0 ]; then
  echo "$now" > "$STATE_DIR/last_busy"
  exit 0
fi

[ -f "$STATE_DIR/last_busy" ] || echo "$now" > "$STATE_DIR/last_busy"
last=$(cat "$STATE_DIR/last_busy" 2>/dev/null || echo "$now")
used=$(gpu_used); used=${used:-0}
procs=$(nvidia-smi --query-compute-apps=pid --format=csv,noheader -i 0 2>/dev/null | grep -c . || true)

# 3) 泄漏预警：显存占用高但 GPU0 上没有任何计算进程
if [ "$used" -gt 4000 ] && [ "${procs:-0}" -eq 0 ]; then
  n=$(( $(cat "$STATE_DIR/leak_hits" 2>/dev/null || echo 0) + 1 ))
  echo "$n" > "$STATE_DIR/leak_hits"
  [ "$n" -eq 2 ] && log "警告：GPU0 占用 ${used}MiB 但无计算进程，疑似显存泄漏，需人工处理"
else
  echo 0 > "$STATE_DIR/leak_hits"
fi

# 4) 空闲超过阈值则请求 ComfyUI 卸载模型并释放显存
if [ $((now-last)) -ge "$IDLE_SECONDS" ] && [ "$used" -gt 2000 ]; then
  if curl -fsS -m 10 -X POST "$HOST/free" -H 'Content-Type: application/json' \
       -d '{"unload_models":true,"free_memory":true}' >/dev/null 2>&1; then
    sleep 3
    after=$(gpu_used)
    log "空闲 $((now-last))s，已释放显存 ${used}MiB -> ${after:-?}MiB"
  else
    log "调用 /free 失败"
  fi
  echo "$now" > "$STATE_DIR/last_busy"
fi
exit 0
