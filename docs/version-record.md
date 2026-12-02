# 版本记录

## v1.0.0

| 项目 | 值 |
| --- | --- |
| 镜像地址 | `ghcr.io/mjxcreator/comfyui` |
| 镜像标签 | `v1.0.0`（发布版本）、`latest`（跟随最新） |
| 构建主机 | 远端 Linux / Ubuntu 26.04.1 / RTX 4090 D ×2 |
| 构建方式 | Docker legacy builder（Docker 29.1.3） |
| 构建时间 | 2026-12-02 |

### 基础镜像

| 项目 | 值 |
| --- | --- |
| 名称 | `python:3.12-slim-bookworm` |
| digest | `sha256:44cf1793efa7c7a476bb0f2cff81443f4a072c90c1cb127e2924933daa3e8c64` |
| 操作系统 | Debian 12 (bookworm) |

### 运行时组件

| 组件 | 版本 |
| --- | --- |
| Python | 3.12 |
| PyTorch | 2.11.0+cu128 |
| torchvision | 0.26.0+cu128 |
| torchaudio | 2.11.0+cu128 |
| CUDA Runtime | 12.8（随 PyTorch wheel） |
| 宿主机驱动 | 615.71.09（CUDA UMD 13.4，未修改） |
| NVIDIA Container Toolkit | 1.20.2 |

### ComfyUI 源码

| 项目 | 值 |
| --- | --- |
| 版本 | v0.47.0 |
| commit | `4ff9e8438fef74e5953a852e9ce22b738f0c837a` |
| 获取方式 | GitCode 官方镜像克隆（commit 与 GitHub 上游一致） |
| 源码包 | `ComfyUI-v0.47.0.tar.gz` |
| 源码包 sha256 | `7e3ce86281fee2c88de2912966e1f0eabd2ab0efeba4c3fa686d72d8aee2968e` |

### 自定义节点

v1.0.0 为纯净基础环境，未安装任何自定义节点。后续节点版本单独记录。

### 构建镜像源

| 用途 | 源 |
| --- | --- |
| Debian apt | `https://mirrors.aliyun.com/debian` |
| Python 依赖 | `https://mirrors.aliyun.com/pypi/simple/` |
| PyTorch | `https://mirrors.nju.edu.cn/pytorch/whl/cu128` |
| 基础镜像 | Docker Hub 镜像加速 `https://docker.m.daocloud.io` |

### 依赖锁定

构建后从镜像内导出完整依赖版本，见 `requirements.lock`。

### 发布 digest

推送 GHCR 后由 `scripts/push.sh` 输出并补充到此处。

---

## 变更历史

| 版本 | 日期 | 变更内容 |
| --- | --- | --- |
| v1.0.0 | 2026-12-02 | 首个版本：ComfyUI v0.47.0 + PyTorch 2.11.0+cu128，基础环境 |

## 更新流程

1. 修改 Dockerfile 中的版本参数或源码包。
2. 更新本文件的版本记录。
3. `bash scripts/build.sh vX.Y.Z`
4. 启动并完成 GPU 推理验证。
5. `bash scripts/push.sh vX.Y.Z`
6. 保留旧版本标签，禁止覆盖已发布版本。
