# ComfyUI 部署前环境审计报告

- 审计时间：2026-12-02
- 审计方式：只读检查（未对服务器做任何修改）
- 审计对象：远端 Linux 服务器（RTX 4090 主机）
- 对应需求文档：《ComfyUI 远端 Docker 自有镜像部署需求文档 V2.0》第八章

---

## 1. 系统版本

| 项目 | 结果 |
| --- | --- |
| 发行版 | Ubuntu 26.04.1 LTS (Resolute Raccoon) |
| 内核 | 7.0.0-44-generic |
| 架构 | x86_64 / amd64 |
| 主机名归属 | 当前登录用户 `ubuntu`（uid=1000，在 sudo 组内，但 **sudo 需要交互式密码**） |

## 2. CPU、内存、GPU

| 项目 | 结果 |
| --- | --- |
| CPU | Intel Core i9-14900K，24 核 32 线程 |
| 内存 | 91 GiB（已用 5 GiB，可用 86 GiB） |
| Swap | 2 GiB（/swapfile） |
| GPU 数量 | **2 张** NVIDIA GeForce RTX 4090 D，各 24564 MiB (24GB) |
| GPU 状态 | 均空闲（0% 利用率，约 170MiB 占用），Bus ID 0000:01:00.0 / 0000:07:00.0 |
| 显卡驱动 | 615.71.09（open 内核模块，nvidia-driver-615-open） |
| CUDA 驱动能力 | CUDA UMD 13.4 |

说明：需求文档按单卡 4090 编写，实际服务器为**双卡 4090 D**，可支持双卡并行或按卡分配任务，不影响本次部署方案（默认先用 1 张卡，可配置）。

## 3. 磁盘容量及挂载

| 挂载点 | 设备 | 容量 | 已用 | 可用 | 文件系统 |
| --- | --- | --- | --- | --- | --- |
| `/` | /dev/nvme0n1p2 | 1.8T | 33G (2%) | **1.7T** | ext4 |
| `/boot/efi` | /dev/nvme0n1p1 | 511M | 6.4M | 505M | vfat |
| `/tmp` | tmpfs | 46G | 21M | 46G | tmpfs |

- 无独立数据盘，全部空间位于 NVMe 系统盘 `/`（1.7T 可用），容量充足。
- Docker 数据目录默认将位于 `/var/lib/docker`（同一块盘）。

## 4. Docker / Compose 版本

| 项目 | 结果 |
| --- | --- |
| Docker Engine | **未安装**（`docker` 命令不存在） |
| Docker Compose | 未安装 |
| 现有容器 | 无（Docker 未安装） |
| NVIDIA Container Toolkit | **未安装**（`nvidia-ctk` 不存在） |
| Docker 守护进程配置 | 无 `/etc/docker/daemon.json` |

可安装的软件包（Ubuntu 26.04 官方源）：

| 软件包 | 候选版本 |
| --- | --- |
| docker.io | 29.1.3-0ubuntu4.1 |
| docker-compose-v2 | 2.40.3+ds1-0ubuntu1 |
| nvidia-container-toolkit | 1.20.2-1（来源：NVIDIA CUDA 官方源，已配置） |

## 5. NVIDIA 驱动及 CUDA 兼容性

- 已安装 `nvidia-driver-615-open`，`nvidia-smi` 正常输出，两张 4090 D 均被驱动识别。
- 驱动自带 CUDA 驱动层（UMD 13.4），可向下兼容 CUDA 12.x Runtime。
- 容器内只需安装 CUDA Runtime / cuDNN / PyTorch 轮子，**不需要也无法在容器内安装宿主机驱动**。
- 结论：可直接使用 CUDA 12.8（cu128）版 PyTorch 官方轮子，无需修改驱动。

## 6. 当前 ComfyUI 部署情况

| 检查项 | 结果 |
| --- | --- |
| `/opt/comfyui` | 不存在 |
| `/home/ubuntu/ComfyUI` | 不存在 |
| ComfyUI 相关进程 | 无 |
| 现有模型文件 | 无 |
| 端口 8188 | 空闲，未被占用 |
| `/opt` 目录现状 | 仅存在 `nvidia/`、`todesk/` |

结论：全新环境，无历史数据，不存在覆盖风险。

## 7. 需要安装或升级的组件

| 组件 | 动作 | 说明 |
| --- | --- | --- |
| Docker Engine | **安装** docker.io 29.1.3 | 需 sudo 权限 |
| Docker Compose v2 | **安装** docker-compose-v2 2.40.3 | 需 sudo 权限 |
| NVIDIA Container Toolkit | **安装** nvidia-container-toolkit 1.20.2 | 配置 nvidia runtime |
| NVIDIA 驱动 | 保持现状，不升级 | 需求禁止擅自升级 |
| ComfyUI / PyTorch / CUDA Runtime | 在自有镜像内构建 | 不修改宿主机 |

## 8. 推荐部署目录

按需求文档第四章：

```text
/opt/comfyui/            # 需 sudo 创建并授权给 ubuntu 用户
├── docker/              # Dockerfile / compose.yaml / scripts / docs
├── models/              # 8 类子目录
├── custom_nodes/
├── workflows/{image,video,pixel_art,experimental}
├── input/
├── output/
├── config/extra_model_paths.yaml
├── backups/
└── logs/
```

Docker 数据目录保持默认 `/var/lib/docker`，与数据同盘，1.7T 可用空间足够。

## 9. 预计磁盘占用

| 项目 | 预估 |
| --- | --- |
| ComfyUI 基础镜像（PyTorch cu128 + 依赖） | 15–22 GB |
| Docker 构建缓存 | 5–15 GB |
| 自定义节点 | 0.5–2 GB |
| 模型权重（按 SDXL + Flux + VAE/CLIP 估算） | 30–150 GB（取决于下载内容） |
| 输入/输出/工作流 | 10–100 GB（长期增长） |
| **合计建议预留** | **≥ 200 GB**（当前可用 1.7T，充足） |

## 10. 风险与注意事项

| # | 风险 | 影响 | 处理建议 |
| --- | --- | --- | --- |
| 1 | **Docker Hub 域名被墙/污染**：`registry-1.docker.io`、`auth.docker.io` 解析到 `104.244.43.229`，443 连接超时 | 无法从 Docker Hub 拉取基础镜像，**也无法向个人 Docker Hub 推送镜像**，与需求 3.1/3.3 原方案冲突 | 已确认改用 **GitHub Container Registry（ghcr.io）+ GitHub 代码仓库**（实测 ghcr.io、api.github.com、pkg-containers 均可达）；拉取 Docker Hub 基础镜像时使用 `docker.m.daocloud.io` 等可用镜像源 |
| 2 | sudo 需要交互式密码 | 无法自动执行安装类命令 | 需用户提供执行方式（见问题清单） |
| 3 | Ubuntu 26.04 较新，部分第三方脚本兼容性未知 | 构建或 apt 源可能报错 | 安装全部走 apt 官方源，Dockerfile 基于官方镜像构建，不依赖第三方一键脚本 |
| 4 | Swap 仅 2GB | 极端内存压力下可能 OOM | 91GB 物理内存足够；如需可后续增加 swap（需确认） |
| 5 | 服务器运行 ToDesk 远程桌面服务，SSH 22 端口对外开放 | 属于现有业务，不得改动 | 本次不修改防火墙/SSH；ComfyUI 仅绑定 127.0.0.1:8188 |
| 6 | 双 GPU，ComfyUI 默认只用 1 张 | 资源未充分利用 | 默认 `CUDA_VISIBLE_DEVICES=0`，后续可调整 |
| 7 | 网络仅 IPv4 可用（无 IPv6 默认路由） | 部分解析到 IPv6 的域名会超时 | Docker 与命令统一走 IPv4 |

## 11. 审计结论

- 硬件条件完全满足：双 4090 D、91GB 内存、1.7T NVMe。
- 软件层面为全新环境：Docker、Compose、NVIDIA Container Toolkit 均需安装。
- **唯一阻塞项**：Docker Hub 不可达，需要先确定替代镜像仓库方案；以及安装阶段需要 sudo 密码。

审计通过（待用户确认后进入阶段二）。
