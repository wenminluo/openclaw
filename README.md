# OpenClaw Docker 部署指南

## 🎯 方案 B：GitHub Actions 自动构建

通过 GitHub Container Registry (ghcr.io) 自动构建和分发 Docker 镜像。

---

## 📋 目录

- [快速开始](#快速开始)
- [GitHub Actions 配置](#github-actions-配置)
- [部署到新服务器](#部署到新服务器)
- [手动部署](#手动部署)
- [常见问题](#常见问题)

---

## 🚀 快速开始

### 1. GitHub Actions 自动构建

当代码推送到 main 分支时，GitHub Actions 会自动：

1. 构建 Docker 镜像（amd64 + arm64）
2. 推送到 ghcr.io
3. 生成多平台 Manifest

镜像地址：
```
ghcr.io/<用户名>/openclaw:latest
```

### 2. 在新服务器上部署

```bash
# 1. 登录 GitHub Container Registry
export GHCR_TOKEN="你的GitHub Token"
echo $GHCR_TOKEN | docker login ghcr.io -u <用户名> --password-stdin

# 2. 拉取镜像
docker pull ghcr.io/<用户名>/openclaw:latest

# 3. 创建目录
mkdir -p ~/openclaw/{config,workspace,extensions,media,ollama}

# 4. 复制配置
scp -r user@旧服务器:~/openclaw/config ~/
scp -r user@旧服务器:~/openclaw/workspace ~/

# 5. 创建 docker-compose.yml
cat > ~/openclaw/docker-compose.yml << 'EOF'
version: '3.8'
services:
  openclaw:
    image: ghcr.io/<用户名>/openclaw:latest
    container_name: openclaw
    restart: unless-stopped
    ports:
      - "18789:18789"
    volumes:
      - ./config:/home/node/.openclaw:ro
      - ./workspace:/home/node/.openclaw/workspace
      - ./extensions:/home/node/.openclaw/extensions
      - ./media:/home/node/.openclaw/media
    environment:
      - NODE_ENV=production
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:18789/api/status"]
      interval: 30s
      timeout: 10s
      retries: 3

  ollama:
    image: ollama/ollama:latest
    container_name: openclaw-ollama
    restart: unless-stopped
    ports:
      - "11434:11434"
    volumes:
      - ./ollama:/root/.ollama
    environment:
      - OLLAMA_GPU_ENABLED=false
EOF

# 6. 启动
docker compose up -d
```

---

## 🔧 GitHub Actions 配置

现有配置位置：`.github/workflows/docker-release.yml`

### 触发构建

```bash
cd ~/.openclaw-src
git add -A
git commit -m "Update docker"
git push
```

构建完成后，镜像标签：
- `ghcr.io/<用户>/openclaw:latest`
- `ghcr.io/<用户>/openclaw:<版本号>`

---

## 📦 部署到新服务器

### 使用部署脚本

```bash
# 在本地执行
cd ~/.openclaw/docker
./deploy.sh <服务器IP>
```

### 手动部署

```bash
# 1. 登录服务器
ssh user@<服务器IP>

# 2. 安装 Docker
curl -fsSL https://get.docker.com | sh

# 3. 创建目录
mkdir -p ~/openclaw/{config,workspace,extensions,media,ollama}

# 4. 从旧服务器复制配置
scp -r user@旧服务器IP:~/openclaw/config ~/
scp -r user@旧服务器IP:~/openclaw/workspace ~/

# 5. 登录 Container Registry
export GHCR_TOKEN="你的GitHub Token"
echo $GHCR_TOKEN | docker login ghcr.io -u <用户名> --password-stdin

# 6. 创建 docker-compose.yml (见上方)

# 7. 启动
docker compose up -d
```

---

## 🐳 手动构建（不推荐）

如果 GitHub Actions 不可用，可以手动构建：

```bash
# 1. 在能访问 Docker Hub 的机器上
cd ~/.openclaw-src
docker build -t openclaw:latest .
docker save -o openclaw.tar openclaw:latest

# 2. 传输到目标服务器
scp openclaw.tar user@新服务器:~/

# 3. 在目标服务器加载
docker load -i openclaw.tar
docker tag openclaw:latest openclaw:latest
```

---

## ❓ 常见问题

### Q1: GitHub Actions 构建失败？

检查：
1. GitHub Token 权限 (packages: write)
2. Dockerfile 语法
3. 磁盘空间

### Q2: 镜像拉取失败？

```bash
# 确认登录
docker login ghcr.io

# 检查镜像标签
curl -H "Authorization: Bearer $GHCR_TOKEN" \
  https://ghcr.io/v2/<用户名>/openclaw/tags/list
```

### Q3: 容器启动失败？

```bash
# 查看日志
docker compose logs openclaw

# 检查端口
lsof -i :18789
```

### Q4: Ollama 模型丢失？

```bash
# 从旧服务器复制模型目录
scp -r user@旧服务器:~/.ollama/models/* ~/openclaw/ollama/models/
```

### Q5: 配置不生效？

确保挂载的是正确的配置文件路径：
```yaml
volumes:
  - ./config:/home/node/.openclaw:ro
```

---

## 📊 文件大小

| 组件 | 大小 |
|------|------|
| OpenClaw 镜像 | ~500MB |
| Ollama 镜像 | ~1GB |
| 配置+工作区 | ~300MB |
| Ollama 模型 | ~1.5GB (外部挂载) |

---

## 🔄 迁移检查清单

- [ ] GitHub Actions 构建成功
- [ ] 镜像推送到 ghcr.io
- [ ] 新服务器 Docker 安装
- [ ] 配置目录复制
- [ ] 工作区数据复制
- [ ] 飞书/OAuth 重新授权
- [ ] 健康检查通过
- [ ] 外网访问测试

---

## 📞 支持

- GitHub Issues: https://github.com/openclaw/openclaw/issues
- Discord: https://discord.gg/clawd
