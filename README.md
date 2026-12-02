# ComfyUI 自有镜像部署包

远端 Linux + NVIDIA RTX 4090 D 上，使用 Docker Compose 运行 ComfyUI，镜像构建并发布到 GitHub Container Registry（`ghcr.io`）。

## 目录结构

```text
comfyui-deployment/
├── Dockerfile                 # 镜像构建文件（固定 ComfyUI commit / PyTorch 版本）
├── entrypoint.sh              # 容器入口
├── compose.yaml               # 编排文件（仅绑定 127.0.0.1:8188）
├── extra_model_paths.yaml     # 模型路径配置（构建进镜像）
├── .env.example               # 环境变量模板
├── requirements.lock          # 构建后导出的完整依赖锁定
├── docs/                      # 部署 / 版本 / 备份 / 迁移 / 排错文档
└── scripts/                   # 构建、推送、启停、更新脚本
```

## 快速开始

```bash
cd /opt/comfyui/docker

# 1. 准备环境变量
cp .env.example .env

# 2. 构建镜像（首次约 40-70 分钟，取决于网络；已预置国内镜像源）
bash scripts/build.sh v1.0.0

# 3. 启动
bash scripts/start.sh

# 4. 宿主机自检
curl -s http://127.0.0.1:8188/system_stats

# 5. 停止
bash scripts/stop.sh
```

Windows 本地建立 SSH 隧道后访问：

```powershell
ssh -N -L 8188:127.0.0.1:8188 ubuntu@<服务器IP>
# 浏览器打开 http://127.0.0.1:8188
```

## 关键约束

- ComfyUI 端口**只绑定** `127.0.0.1:8188`，不向公网开放。
- 模型权重不打包进镜像，统一放在 `/opt/comfyui/models`。
- 镜像版本通过 `COMFYUI_TAG` 指定，不使用浮动 `latest` 部署。
- 凭据（GitHub PAT）只通过 `docker login` 交互输入，不写入文件。

## 版本信息（v1.0.0）

| 组件 | 版本 |
| --- | --- |
| 基础镜像 | python:3.12-slim-bookworm |
| ComfyUI | v0.47.0（commit 4ff9e8438fef74e5953a852e9ce22b738f0c837a） |
| Python | 3.12 |
| PyTorch | 2.11.0+cu128 |
| torchvision / torchaudio | 0.26.0+cu128 / 2.11.0+cu128 |
| CUDA Runtime | 12.8（随 PyTorch wheel） |

详细记录见 [docs/version-record.md](docs/version-record.md)。

## 文档索引

- [环境审计报告](docs/environment-audit.md)
- [部署指南](docs/deployment-guide.md)
- [版本记录](docs/version-record.md)
- [备份与恢复](docs/backup-restore.md)
- [迁移指南](docs/migration-guide.md)
- [故障排查](docs/troubleshooting.md)
