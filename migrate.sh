#!/bin/bash
# ============================================
# OpenClaw Docker 迁移脚本
# ============================================
# 用法: ./migrate.sh [环境]
#  环境: dev (默认), prod
# ============================================

set -e

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}🚀 OpenClaw Docker 迁移脚本${NC}"
echo "================================"

# 环境变量
ENV=${1:-dev}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="${SCRIPT_DIR}/backups/$(date +%Y%m%d_%H%M%S)"

# 加载环境配置
if [ -f ".env.${ENV}" ]; then
    source ".env.${ENV}"
    echo -e "${GREEN}✅ 加载环境配置: ${ENV}${NC}"
else
    echo -e "${YELLOW}⚠️  未找到 .env.${ENV}，使用默认配置${NC}"
fi

# 步骤 1: 备份当前配置
echo -e "\n${YELLOW}📦 步骤 1: 备份当前配置${NC}"
mkdir -p "${BACKUP_DIR}"
cp -r ~/.openclaw/workspace "${BACKUP_DIR}/" 2>/dev/null || true
cp ~/.openclaw/openclaw.json "${BACKUP_DIR}/" 2>/dev/null || true
cp ~/.openclaw/config.yaml "${BACKUP_DIR}/" 2>/dev/null || true
echo -e "${GREEN}✅ 备份完成: ${BACKUP_DIR}${NC}"

# 步骤 2: 构建 Docker 镜像
echo -e "\n${YELLOW}🔨 步骤 2: 构建 Docker 镜像${NC}"
cd "${SCRIPT_DIR}"
docker build -t openclaw:latest .
echo -e "${GREEN}✅ 镜像构建完成${NC}"

# 步骤 3: 创建必要目录
echo -e "\n${YELLOW}📁 步骤 3: 创建必要目录${NC}"
mkdir -p config workspace extensions media ollama
echo -e "${GREEN}✅ 目录创建完成${NC}"

# 步骤 4: 复制配置
echo -e "\n${YELLOW}📋 步骤 4: 复制配置${NC}"
cp -r "${BACKUP_DIR}/workspace" ./
cp "${BACKUP_DIR}/openclaw.json" ./config/ 2>/dev/null || true
cp "${BACKUP_DIR}/config.yaml" ./config/ 2>/dev/null || true
echo -e "${GREEN}✅ 配置复制完成${NC}"

# 步骤 5: 测试运行
echo -e "\n${YELLOW}🧪 步骤 5: 测试运行${NC}"
docker compose down 2>/dev/null || true
docker compose up -d
sleep 5

# 健康检查
if curl -sf http://localhost:18789/api/status > /dev/null 2>&1; then
    echo -e "${GREEN}✅ OpenClaw 运行正常！${NC}"
    echo -e "\n${GREEN}🎉 迁移完成！${NC}"
    echo -e "访问地址: http://localhost:18789"
else
    echo -e "${RED}❌ 健康检查失败，查看日志: docker compose logs${NC}"
    exit 1
fi

echo -e "\n${YELLOW}📝 下一步:${NC}"
echo "  1. 测试完整功能"
echo "  2. 推送到镜像仓库 (可选): docker tag openclaw:latest your-registry/openclaw:latest"
echo "  3. 部署到新服务器"
