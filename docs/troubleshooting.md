# 故障排查

## 1. 构建阶段

### `docker build` 报 `unknown flag: --progress`
本机未安装 buildx，使用传统构建器即可：

```bash
docker build -t ghcr.io/mjxcreator/comfyui:v1.0.0 .
```

### 拉取基础镜像超时
`registry-1.docker.io` 在本机不可达，必须依赖 `/etc/docker/daemon.json` 中的镜像加速：

```json
"registry-mirrors": ["https://docker.m.daocloud.io"]
```

修改后执行 `sudo systemctl restart docker`。

### pip 下载 PyTorch 失败
确认 `download.pytorch.org` 可达：

```bash
curl -I https://download.pytorch.org/whl/cu128/torch/
```

## 2. 启动阶段

### 端口被占用
```bash
ss -lntp | grep 8188
```
修改 `.env` 中 `COMFYUI_PORT` 后重启，并把 SSH 隧道本地端口同步调整。

### 容器启动即退出
```bash
docker compose logs --tail=100
docker compose run --rm --entrypoint sh comfyui
```

### `could not select device driver "" with capabilities: [[gpu]]`
NVIDIA Container Toolkit 未生效：

```bash
nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
docker info --format '{{json .Runtimes}}'
```

应看到 `nvidia` runtime。

### 容器内看不到 GPU
```bash
docker run --rm --gpus all nvidia/cuda:12.8.1-base-ubuntu24.04 nvidia-smi -L
```
若宿主机 `nvidia-smi` 正常而容器失败，检查 `NVIDIA_VISIBLE_DEVICES` 与 `device_ids` 配置是否冲突。

### 显存不足 / OOM
- 4090 D 为 24GB，Flux 等大模型需配合 fp8 或 GGUF 量化版本。
- `shm_size` 已设为 8GB；若使用大 batch，可提高该值。

## 3. 运行阶段

### 页面能打开但生成报错
优先查看容器日志，常见原因：
- 模型文件缺失或路径不对：检查 `/opt/comfyui/models` 下对应子目录。
- 自定义节点依赖缺失：该节点需要 `pip install`，需重建镜像或进入容器安装后固化。

### 工作流丢失
确认挂载生效：

```bash
docker compose exec comfyui ls /opt/ComfyUI/user/default/workflows
ls /opt/comfyui/workflows
```

### 文件权限问题
容器以 root 运行，宿主输出文件属主为 root。如需由 ubuntu 管理：

```bash
sudo chown -R ubuntu:ubuntu /opt/comfyui/output /opt/comfyui/input
```

## 4. 数据与镜像

### 拉取自己的镜像报 `unauthorized`
私有仓库需先登录：

```bash
docker login ghcr.io -u <GitHub用户名>
# 密码处输入 PAT（write:packages 权限）
```

### 回滚到旧版本
```bash
sed -i 's/^COMFYUI_TAG=.*/COMFYUI_TAG=v1.0.0/' .env
docker compose up -d
```

## 5. 日志位置

| 内容 | 位置 |
| --- | --- |
| 容器标准输出 | `docker compose logs` |
| Docker 守护进程 | `journalctl -u docker` |
| 构建日志 | 运行构建时的终端输出 |
| 应用日志目录 | `/opt/comfyui/logs`（如需可挂载） |

## 6. 容器卡死：取消任务后无法停止（GPU 显存不释放）

现象：点击取消后日志持续打印 `Cancelling running prompt` 但不退出，`docker rm -f` 报
`tried to kill container, but did not receive an exit event`，`nvidia-smi` 显示显存被占用但没有进程。

原因：大模型（如 Qwen-Image 19GB）在加载/卸载阶段被中断，CUDA 上下文死锁，容器 PID 1
收不到退出事件，进程无法被信号杀死。

处置顺序：

1. 尝试中断与清理队列：`curl -X POST http://127.0.0.1:8188/interrupt`
2. 重启守护进程：`sudo systemctl restart docker`
3. 仍失败时定位卡死进程并强杀 PID 1：
```bash
ps -eo pid,ppid,stat,comm | grep -E "docker-init|python"
sudo kill -9 <docker-init 的 PID>
```
4. 以上均无效（进程为不可中断状态）时，用空闲 GPU 临时起应急实例，服务先行恢复：
```bash
docker compose -p comfyui2 -f compose.yaml -f compose.gpu1.yaml up -d
```
   然后用 `http://<服务器IP>:8189` 访问。卡死容器占用的显存只能在重启服务器后回收。
5. 预防：不要在大模型"加载中"阶段点取消，等进度条进入采样阶段再中断；
   `compose.yaml` 已启用 `init: true`，避免僵尸进程。

## 7. 大模型加载卡死与显存跑满的根治措施

### 根因

ComfyUI 0.47 默认启用三个新特性：`cudaMallocAsync` 分配器、DynamicVRAM、异步权重卸载。
当模型总大小超过显存时（Qwen-Image 2512 主模型 20GB + 文本编码器 8.8GB = 29GB > 24GB），
分配器进入活锁，表现为**模型加载阶段一直卡住**；此时点取消会触发 CUDA 上下文死锁，
进程进入 `D` 状态，连 `kill -9` 都无效，只能重启服务器回收。

### 已实施的配置（compose.yaml 与 Dockerfile）

```
--disable-cuda-malloc      经典缓存分配器，避免 cudaMallocAsync 超配时死锁
--disable-dynamic-vram     传统估算式加载，超配时按需卸载而非活锁
--disable-async-offload    同步卸载，加载过程可预测
--reserve-vram 1           始终预留 1GB 显存给桌面和其他进程
PYTORCH_CUDA_ALLOC_CONF=expandable_segments:True   降低大模型加载的显存碎片
```

实测：Qwen-Image 2512、1328×1328、50 步，120 秒完成，峰值显存 20.6GiB，
仍有约 3.4GB 空闲，不再出现加载卡死。

### 自动释放与健康守护

`comfyui-guard.timer` 每 5 分钟执行 `scripts/comfyui-guard.sh`：

- 队列空闲超过 10 分钟 → 调用 `/free` 卸载模型释放显存（实测 15.6GB → 668MB）
- 连续 3 次健康检查失败 → 自动 `docker restart comfyui`
- GPU0 占用超过 4GB 但无计算进程 → 写入泄漏告警（需人工处理）

一次性安装（需要 sudo）：

```bash
sudo cp /home/ubuntu/workspace/ComfyUI/comfyui-deployment/systemd/comfyui-guard.service \
        /home/ubuntu/workspace/ComfyUI/comfyui-deployment/systemd/comfyui-guard.timer /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now comfyui-guard.timer
systemctl list-timers comfyui-guard.timer
```

日志：`/opt/comfyui/logs/guard.log`。空闲阈值可在 `comfyui-guard.service` 的
`Environment=IDLE_SECONDS=600` 调整。
