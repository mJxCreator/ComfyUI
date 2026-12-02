# 迁移指南（更换服务器）

目标：在一台全新的 Linux 服务器上，通过 GHCR 镜像 + 数据备份，恢复出与当前完全一致的 ComfyUI 环境。

## 1. 新服务器前置条件

- Ubuntu 22.04 / 24.04 / 26.04（x86_64）
- NVIDIA 驱动已安装，`nvidia-smi` 正常
- 可访问 `ghcr.io`（本主机实测可达）
- 磁盘 ≥ 200GB

## 2. 安装 Docker 环境

将本部署包的 `scripts/bootstrap-docker.sh` 拷贝到新服务器后执行：

```bash
sudo bash bootstrap-docker.sh
```

重新登录终端使 docker 组生效。

## 3. 获取部署文件

方式一（推荐，GitHub 仓库）：

```bash
git clone https://github.com/mJxCreator/ComfyUI.git comfyui-deployment
mkdir -p /opt/comfyui/docker
cp -a comfyui-deployment/. /opt/comfyui/docker/
```

方式二（从旧服务器复制）：直接复制 `/opt/comfyui/docker`。

## 4. 登录 GHCR 并拉取镜像

```bash
docker login ghcr.io -u <GitHub用户名>   # 密码输入 PAT（read:packages 即可拉取）
docker pull ghcr.io/mjxcreator/comfyui:v1.0.0
```

> 仓库若为 public，可跳过 login。

## 5. 恢复数据

```bash
cd /opt/comfyui/docker
docker compose down

sudo tar -xzf comfyui-config-<TS>.tar.gz -C /opt/comfyui
# 如备份包含模型：
sudo tar -xzf comfyui-full-<TS>.tar.gz -C /opt/comfyui
sudo chown -R ubuntu:ubuntu /opt/comfyui
```

## 6. 启动并验收

```bash
cp .env.example .env
sed -i 's|^COMFYUI_HOME=.*|COMFYUI_HOME=/opt/comfyui|' .env
docker compose up -d
docker compose ps
curl -s http://127.0.0.1:8188/system_stats
```

GPU 验收：

```bash
docker compose exec comfyui python -c "import torch;print(torch.cuda.is_available(), torch.cuda.get_device_name(0))"
```

## 7. 迁移检查清单

- [ ] Docker / Compose / NVIDIA Container Toolkit 正常
- [ ] `docker pull` 指定版本成功
- [ ] 工作流文件数量与新服务器一致
- [ ] 模型目录结构与文件大小一致
- [ ] 容器内 `torch.cuda.is_available()` 为 True
- [ ] 页面可访问，且能完成一次实际生成
- [ ] 端口仍只绑定 `127.0.0.1:8188`

## 8. 常见迁移问题

| 问题 | 处理 |
| --- | --- |
| `unauthorized` | 私库需先 `docker login ghcr.io` |
| 拉不到镜像 | 检查网络是否能访问 `ghcr.io`，必要时配置代理 |
| 目录权限异常 | `sudo chown -R ubuntu:ubuntu /opt/comfyui` |
| GPU 不可用 | 重新执行 `bootstrap-docker.sh` 中的 toolkit 配置部分 |
| 工作流缺失 | 确认挂载 `/opt/comfyui/workflows` → `/opt/ComfyUI/user/default/workflows` |
