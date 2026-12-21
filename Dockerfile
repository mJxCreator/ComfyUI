# syntax=docker/dockerfile:1
#
# ComfyUI 自有镜像
# 基础镜像：python:3.12-slim（Debian bookworm）
# CUDA Runtime 由 PyTorch cu128 wheel 自带，无需 nvidia/cuda 基础镜像
# apt / pip / PyTorch 均走国内镜像源，适应本服务器网络环境
#
# 版本固定说明见 docs/version-record.md

FROM python:3.12-slim-bookworm

ARG TORCH_VERSION=2.11.0
ARG TORCHVISION_VERSION=0.26.0
ARG TORCHAUDIO_VERSION=2.11.0
ARG TORCH_INDEX_URL=https://mirrors.nju.edu.cn/pytorch/whl/cu128
ARG PIP_INDEX_URL=https://mirrors.aliyun.com/pypi/simple/
ARG DEBIAN_MIRROR=https://mirrors.aliyun.com/debian
ARG DEBIAN_SECURITY_MIRROR=https://mirrors.aliyun.com/debian-security

ENV PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    DEBIAN_FRONTEND=noninteractive \
    TZ=Asia/Shanghai

# 1) 重写 Debian 软件源为阿里云（deb822 格式）
RUN set -eux; \
    rm -f /etc/apt/sources.list; \
    printf 'Types: deb\nURIs: %s\nSuites: bookworm bookworm-updates\nComponents: main\nSigned-By: /usr/share/keyrings/debian-archive-keyring.gpg\n\nTypes: deb\nURIs: %s\nSuites: bookworm-security\nComponents: main\nSigned-By: /usr/share/keyrings/debian-archive-keyring.gpg\n' \
      "${DEBIAN_MIRROR}" "${DEBIAN_SECURITY_MIRROR}" \
      > /etc/apt/sources.list.d/debian.sources; \
    cat /etc/apt/sources.list.d/debian.sources

# 2) 运行期系统依赖：git、ffmpeg（视频节点）、opencv 相关图形库
RUN rm -rf /var/lib/apt/lists/* \
    && apt-get -o Acquire::Retries=5 -o Acquire::Languages=none update \
    && apt-get -o Acquire::Languages=none install -y --no-install-recommends \
        ca-certificates \
        curl \
        git \
        ffmpeg \
        libgl1 \
        libglib2.0-0 \
        libsm6 \
        libxext6 \
        libxrender1 \
    && rm -rf /var/lib/apt/lists/*

# 3) PyTorch（CUDA 12.8 Runtime 随 wheel 安装）
RUN pip install \
        --index-url ${TORCH_INDEX_URL} \
        torch==${TORCH_VERSION} \
        torchvision==${TORCHVISION_VERSION} \
        torchaudio==${TORCHAUDIO_VERSION}

# 4) ComfyUI 源码（v0.47.0，commit 4ff9e84，随构建上下文提供）
#    源码取自 GitCode 官方镜像，commit 与 GitHub 上游一致，sha256 见 docs/version-record.md
ADD ComfyUI-v0.47.0.tar.gz /opt/
RUN mv /opt/ComfyUI-0.47.0 /opt/ComfyUI

# 5) ComfyUI 依赖（torch 已安装，不会被重复安装）
RUN cd /opt/ComfyUI && pip install --index-url ${PIP_INDEX_URL} -r requirements.txt

WORKDIR /opt/ComfyUI

COPY extra_model_paths.yaml /opt/ComfyUI/extra_model_paths.yaml
COPY entrypoint.sh /usr/local/bin/comfyui-entrypoint.sh
RUN chmod +x /usr/local/bin/comfyui-entrypoint.sh

EXPOSE 8188

ENTRYPOINT ["/usr/local/bin/comfyui-entrypoint.sh"]
# 稳定性参数见 compose.yaml 注释：经典分配器 + 传统加载 + 预留 1GB 显存
CMD ["--listen", "0.0.0.0", "--port", "8188", \
     "--disable-cuda-malloc", "--disable-dynamic-vram", "--disable-async-offload", \
     "--reserve-vram", "1"]
