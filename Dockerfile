# ============================================
# OpenClaw Docker 镜像
# ============================================
# 目标：可移植的 AI 助手环境
# 特点：轻量、模块化、支持ollama
# ============================================

# 基础镜像：Node.js 22 + Python + Git
FROM node:22-bookworm-slim

# 元数据
LABEL maintainer="Tony <tony@openclaw.ai>"
LABEL description="OpenClaw AI Assistant Container"
LABEL version="2026.2.9"

# ============================================
# 环境变量
# ============================================
ENV NODE_ENV=production
ENV OPENCLAW_HOME=/home/openclaw
ENV OLLAMA_HOST=http://localhost:11434

# ============================================
# 系统依赖
# ============================================
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 \
    python3-pip \
    git \
    curl \
    ca-certificates \
    unzip \
    libnss3 \
    libnspr4 \
    libatk1.0-0 \
    libatk-bridge2.0-0 \
    libcups2 \
    libdrm2 \
    libdbus-1-3 \
    libxkbcommon0 \
    libxcomposite1 \
    libxdamage1 \
    libxfixes3 \
    libxrandr2 \
    libgbm1 \
    libasound2 \
    libpango-1.0-0 \
    libcairo2 \
    && rm -rf /var/lib/apt/lists/*

# ============================================
# 安装 OpenClaw
# ============================================
RUN npm install -g openclaw@latest

# ============================================
# 创建目录结构
# ============================================
RUN mkdir -p ${OPENCLAW_HOME}/.openclaw/workspace \
             ${OPENCLAW_HOME}/.openclaw/extensions \
             ${OPENCLAW_HOME}/.ollama/models \
             ${OPENCLAW_HOME}/.openclaw/media \
             ${OPENCLAW_HOME}/.openclaw/canvas \
             && chown -R node:node ${OPENCLAW_HOME}

WORKDIR ${OPENCLAW_HOME}/.openclaw/workspace

# ============================================
# 端口说明
# ============================================
# - 18789: OpenClaw 主服务端口
# - 11434: Ollama API 端口 (如果内置ollama)
EXPOSE 18789 11434

# ============================================
# 健康检查
# ============================================
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:18789/api/status || exit 1

# ============================================
# 启动命令
# ============================================
# 默认启动 OpenClaw (不含ollama)
# ollama 需要单独容器或外部运行
CMD ["openclaw", "start", "--port", "18789", "--bind", "0.0.0.0"]
