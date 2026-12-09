# 版本记录

## v1.0.0

| 项目 | 值 |
| --- | --- |
| 镜像地址 | `ghcr.io/mjxcreator/comfyui` |
| 镜像标签 | `v1.0.0`（发布版本）、`latest`（跟随最新） |
| 镜像 ID | `sha256:48b182d23f2a301e2551d8b11a9dcf516b675c38a572abf03544414be2cbd1f7` |
| 镜像大小 | 14.9 GB |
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

### 模型清单（像素风，部署实例）

模型不打包进镜像，放在宿主机 `/opt/comfyui/models`。

| 类型 | 文件 | 大小 | 来源 | 校验 |
| --- | --- | --- | --- | --- |
| Checkpoint | `sd_xl_base_1.0.safetensors` | 6.94 GB | ModelScope `AI-ModelScope/stable-diffusion-xl-base-1.0` | 未做哈希校验 |
| VAE | `sdxl_vae.safetensors` | 334.6 MB | ModelScope `AI-ModelScope/sdxl-vae-fp16-fix` | 未做哈希校验 |
| LoRA | `pixel-art-xl.safetensors` | 170.5 MB | HuggingFace `nerijs/pixel-art-xl`（经 hf-mirror 下载） | sha256 `4234637cb80c998f41e348e6a6cb6bc20d8d038b2b0f256b6129b3b5e353eef7` |

### 模型清单（Z-Image Turbo，ComfyUI 内置模板）

| 类型 | 文件 | 大小 | 存放目录 | 来源 |
| --- | --- | --- | --- | --- |
| UNet | `z_image_turbo_bf16.safetensors` | 11.46 GiB | `models/diffusion_models` | ModelScope `Comfy-Org/z_image_turbo` |
| 文本编码器 | `qwen_3_4b.safetensors` | 7.49 GiB | `models/text_encoders` | 同上 |
| VAE | `ae.safetensors` | 0.31 GiB | `models/vae` | 同上 |

对应 ComfyUI 内置模板 `image_z_image_turbo.json`，参数：8 步、CFG 1.0、`res_multistep`、`simple`、shift 3、CLIPLoader 类型 `lumina2`。

### 模型清单（Qwen-Image 2512，文生图主力）

| 类型 | 文件 | 大小 | 存放目录 | 来源 |
| --- | --- | --- | --- | --- |
| UNet | `qwen_image_2512_fp8_e4m3fn.safetensors` | 19.03 GiB | `models/diffusion_models` | ModelScope `Comfy-Org/Qwen-Image_ComfyUI` |
| 文本编码器 | `qwen_2.5_vl_7b_fp8_scaled.safetensors` | 8.74 GiB | `models/text_encoders` | 同上 |
| VAE | `qwen_image_vae.safetensors` | 0.24 GiB | `models/vae` | 同上 |

参数：1328×1328、50 步、CFG 4.0、`euler`、`simple`、shift 3.1，CLIPLoader 类型 `qwen_image`。工作流 `workflows/qwen_image_t2i.json`（UI 格式，网页可直接打开）。

对应工作流：`/opt/comfyui/workflows/pixel_art/pixel_art_api.json`（API 格式，可用于接口调用）。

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

`ghcr.io/mjxcreator/comfyui@sha256:48b182d23f2a301e2551d8b11a9dcf516b675c38a572abf03544414be2cbd1f7`

| 标签 | digest | 推送时间 |
| --- | --- | --- |
| `v1.0.0` | `sha256:48b182d23f2a301e2551d8b11a9dcf516b675c38a572abf03544414be2cbd1f7` | 2026-12-03 |
| `latest` | 与 `v1.0.0` 相同 | 2026-12-03 |

### 本地验收结果（2026-12-02）

| 项目 | 结果 |
| --- | --- |
| 容器状态 | `Up`，端口 `127.0.0.1:8188` |
| 服务接口 | `GET /system_stats` 返回 comfyui_version 0.47.0 |
| PyTorch | 2.11.0+cu128 |
| CUDA 可用 | True |
| GPU 设备 | NVIDIA GeForce RTX 4090 D，算力 (8, 9) |
| GPU 计算测试 | 8192×8192 matmul 成功，耗时约 0.06s，显存占用 0.51GiB |
| 持久化 | 容器重启后工作流目录数据保留（宿主机 `/opt/comfyui/workflows` 可见） |
| 实际出图 | SDXL + pixel-art-xl LoRA，1024×1024、25 步，生成成功 `output/pixel_acceptance_00001_.png`（1.2MB） |
| 实际出图（Z-Image） | Z-Image Turbo bf16，1024×1024、8 步，生成成功 `output/zimage_acceptance_00001_.png`，耗时约 6 秒 |
| 实际出图（Qwen-Image） | Qwen-Image 2512 fp8，1328×1328、50 步，生成成功 `output/qwen_acceptance_00001_.png`，耗时约 120 秒；中文招牌「山海咖啡」渲染正确 |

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
