# 部署指南

适用环境：Ubuntu 26.04 LTS + NVIDIA RTX 4090 D + Docker Engine 29.x

## 1. 前置条件

| 项目 | 要求 |
| --- | --- |
| NVIDIA 驱动 | 已安装（本机 615.71.09），`nvidia-smi` 正常 |
| Docker Engine | 29.x |
| Docker Compose | v2.40+ |
| NVIDIA Container Toolkit | 1.20+ |
| 端口 | 宿主机 8188 空闲 |
| 磁盘 | `/opt/comfyui` 所在分区 ≥ 200GB 可用 |

首次部署执行一次环境引导脚本（会安装 Docker 相关组件并创建目录）：

```bash
sudo bash scripts/bootstrap-docker.sh
```

脚本内容见 [scripts/bootstrap-docker.sh](../scripts/bootstrap-docker.sh)，包括：

- 安装 `docker.io`、`docker-compose-v2`、`nvidia-container-toolkit`
- 写入 `/etc/docker/daemon.json`（镜像加速、日志轮转、live-restore；已有文件自动备份）
- `nvidia-ctk runtime configure --runtime=docker`
- 将 `ubuntu` 加入 `docker` 组
- 创建 `/opt/comfyui` 持久化目录

执行后需重新登录终端（或 `newgrp docker`）才能免 sudo 使用 docker。

## 2. 部署文件

```bash
mkdir -p /opt/comfyui/docker
cp -a comfyui-deployment/. /opt/comfyui/docker/
cd /opt/comfyui/docker
cp .env.example .env
```

`.env` 关键变量：

| 变量 | 说明 | 默认 |
| --- | --- | --- |
| `COMFYUI_IMAGE` | 镜像地址 | `ghcr.io/mjxcreator/comfyui` |
| `COMFYUI_TAG` | 镜像版本（不使用 latest） | `v1.0.0` |
| `COMFYUI_HOME` | 宿主机数据根目录 | `/opt/comfyui` |
| `COMFYUI_PORT` | 宿主机监听端口（仅 127.0.0.1） | `8188` |
| `NVIDIA_VISIBLE_DEVICES` | 使用的 GPU 编号 | `0` |

## 3. 构建镜像

```bash
bash scripts/build.sh v1.0.0
```

或直接：

```bash
docker build -t ghcr.io/mjxcreator/comfyui:v1.0.0 .
```

构建内容：Python 3.12 → PyTorch 2.11.0+cu128 → ComfyUI v0.47.0（固定 commit）→ ComfyUI 依赖。
模型权重**不会**进入镜像。

## 4. 启动与验证

```bash
bash scripts/start.sh
```

脚本会等待 `/system_stats` 就绪并输出访问地址。手动验证：

```bash
curl -s http://127.0.0.1:8188/system_stats | head
docker compose ps
docker compose logs --tail=50
```

容器内 GPU 验证：

```bash
docker compose exec comfyui python -c "import torch;print(torch.__version__, torch.cuda.is_available(), torch.cuda.get_device_name(0))"
```

## 5. Windows 端访问

```powershell
ssh -N -L 8188:127.0.0.1:8188 ubuntu@<服务器IP>
# 本地端口被占用时：
ssh -N -L 8189:127.0.0.1:8188 ubuntu@<服务器IP>
```

浏览器访问 `http://127.0.0.1:8188`（或 8189）。

## 6. 日常运维

| 操作 | 命令 |
| --- | --- |
| 查看状态 | `docker compose ps` |
| 查看日志 | `docker compose logs -f --tail=100` |
| 重启 | `docker compose restart` |
| 停止 | `bash scripts/stop.sh` |
| 更新到新版本 | `bash scripts/update.sh v1.1.0` |
| 回滚 | 修改 `.env` 中 `COMFYUI_TAG` 为旧版本后 `docker compose up -d` |

> 禁止用 `docker compose down -v`，会删除命名卷（本项目主要数据均为宿主机 bind mount，但仍需避免误操作）。

## 7. 安全约束

- 端口映射固定为 `127.0.0.1:8188:8188`，不得改为 `8188:8188`。
- 不修改服务器 SSH 配置与防火墙。
- GitHub PAT 不写入任何文件，也不提交到仓库。
