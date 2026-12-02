# 备份与恢复

## 1. 需要备份的数据

| 路径 | 内容 | 是否必须 | 说明 |
| --- | --- | --- | --- |
| `/opt/comfyui/docker` | Dockerfile、compose.yaml、.env、脚本 | 必须 | 体积小 |
| `/opt/comfyui/workflows` | 工作流 JSON | 必须 | 体积小 |
| `/opt/comfyui/custom_nodes` | 自定义节点代码 | 必须 | 体积中等 |
| `/opt/comfyui/config` | 配置文件 | 必须 | 体积小 |
| `/opt/comfyui/user` | ComfyUI 用户设置 | 建议 | 体积小 |
| `/opt/comfyui/models` | 模型权重 | 建议 | 体积大，可单独备份 |
| `/opt/comfyui/output` | 生成结果 | 按需 | 体积大 |

## 2. 全量备份（含模型）

```bash
TS=$(date +%Y%m%d-%H%M%S)
sudo tar -czf /opt/comfyui/backups/comfyui-full-$TS.tar.gz \
  -C /opt/comfyui \
  --exclude=backups \
  docker models custom_nodes workflows input output config user
```

> 模型较大时建议改用 `rsync` 增量备份到独立磁盘：
> `rsync -a --delete /opt/comfyui/models/ /mnt/backup/models/`

## 3. 轻量备份（不含模型，推荐高频执行）

```bash
TS=$(date +%Y%m%d-%H%M%S)
sudo tar -czf /opt/comfyui/backups/comfyui-config-$TS.tar.gz \
  -C /opt/comfyui \
  docker workflows custom_nodes config user
```

## 4. 恢复

```bash
# 1. 停止容器
cd /opt/comfyui/docker && docker compose down

# 2. 解压恢复（保持目录层级）
sudo tar -xzf /opt/comfyui/backups/comfyui-full-<TS>.tar.gz -C /opt/comfyui

# 3. 修正权限
sudo chown -R ubuntu:ubuntu /opt/comfyui

# 4. 启动
docker compose up -d
```

## 5. 镜像层面的可复现性

- 代码与依赖：由 GHCR 镜像 + GitHub 仓库共同保证。
- 数据：由上述目录备份保证。
- 恢复后校验：

```bash
docker compose ps
curl -s http://127.0.0.1:8188/system_stats
ls /opt/comfyui/workflows
```

## 6. 备份策略建议

| 数据 | 频率 | 保留 |
| --- | --- | --- |
| workflows / config / docker | 每日或每次修改后 | 30 份 |
| custom_nodes | 每次安装新节点后 | 10 份 |
| models | 下载后归档一次 | 长期 |
| output | 按项目归档 | 按需 |
