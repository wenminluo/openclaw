#!/bin/bash
# ============================================
# OpenClaw 迁移脚本 - 从 WSL2 到 Docker
# ============================================
# 用法: ./deploy.sh [服务器IP]
# ============================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}🚀 OpenClaw Docker 部署脚本${NC}"
echo "================================"

# 检查参数
SERVER_IP=${1:-""}
if [ -z "$SERVER_IP" ]; then
    echo -e "${YELLOW}用法: ./deploy.sh <服务器IP>${NC}"
    echo "示例: ./deploy.sh 192.168.1.100"
    exit 1
fi

# 本地构建并推送
echo -e "\n${YELLOW}📦 步骤 1: 构建并推送镜像到 GitHub${NC}"
cd ~/.openclaw-src

# 检查 Git 状态
if [ -d ".git" ]; then
    echo "提交更改..."
    git add -A
    git commit -m "Update docker config $(date +%Y-%m-%d)" || true
    git push
else
    echo -e "${YELLOW}⚠️  非 Git 仓库，跳过推送${NC}"
fi

echo -e "${GREEN}✅ 镜像将自动通过 GitHub Actions 构建${NC}"
echo -e "   镜像地址: ghcr.io/$USER/openclaw:latest"

echo -e "\n${YELLOW}🖥️  步骤 2: 部署到新服务器${NC}"

# 创建部署脚本
cat > /tmp/openclaw-deploy.sh << 'DEPLOY_EOF'
#!/bin/bash
set -e

# 安装 Docker (如果未安装)
if ! command -v docker &> /dev/null; then
    curl -fsSL https://get.docker.com | sh
    sudo usermod -aG docker $USER
fi

# 创建目录
mkdir -p ~/openclaw/{config,workspace,extensions,media,ollama}

# 复制配置
echo "复制配置..."
# 这里需要手动复制 config 和 workspace 目录

# 创建 docker-compose.yml
cat > ~/openclaw/docker-compose.yml << 'COMPOSE_EOF'
version: '3.8'
services:
  openclaw:
    image: ghcr.io/$GITHUB_USER/openclaw:latest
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

networks:
  default:
    driver: bridge
COMPOSE_EOF

# 拉取并启动
echo "拉取镜像..."
docker compose pull

echo "启动服务..."
docker compose up -d

echo "验证..."
sleep 5
curl -sf http://localhost:18789/api/status && echo -e "\n✅ OpenClaw 运行正常!"
COMPOSE_EOF

chmod +x /tmp/openclaw-deploy.sh

# 复制到服务器
echo -e "${GREEN}复制部署脚本到服务器...${NC}"
scp -r ~/.openclaw/docker/* $USER@$SERVER_IP:~/openclaw/
scp /tmp/openclaw-deploy.sh $USER@$SERVER_IP:~/openclaw/

echo -e "\n${GREEN}✅ 部署文件已复制到服务器${NC}"
echo -e "\n${YELLOW}📋 在服务器上执行:${NC}"
echo "  cd ~/openclaw"
echo "  # 复制你的 config 和 workspace 目录"
echo "  ./deploy.sh"

# 登录 GitHub Container Registry
echo -e "\n${YELLOW}🔐 登录 GitHub Container Registry:${NC}"
echo "  echo \$GITHUB_TOKEN | docker login ghcr.io -u \$GITHUB_USER --password-stdin"
