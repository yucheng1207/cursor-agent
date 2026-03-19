# Cursor Headless CLI - 企业增强版
# 集成: OpenCode 飞书插件、内部镜像源、企业工具链
# 文档: https://cursor.com/docs/cli/headless

FROM ubuntu:22.04

# ---- 1. 基础工具 + 企业工具链 ----
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl ca-certificates \
    git ripgrep jq \
    python3.11 python3-pip \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# ---- 2. Node.js 20 (for Feishu plugin via npm) ----
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && \
    apt-get install -y --no-install-recommends nodejs && \
    apt-get clean && rm -rf /var/lib/apt/lists/* && \
    echo "✓ Node.js: $(node --version), npm: $(npm --version)"

# ---- 3. Python 包管理工具 ----
RUN python3.11 -m pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir uv && \
    echo "✓ Python: $(python3.11 --version)"

# ---- 4. 企业内部镜像源配置 ----
COPY config/npmrc /root/.npmrc
COPY config/npmrc /etc/npmrc
COPY config/pip.conf /root/.pip/pip.conf
COPY config/pip.conf /etc/pip/pip.conf

# ---- 5. 飞书插件配置 ----
# 配置文件中的 ${FEISHU_APP_ID} 等占位符在运行时由 env var 替换
COPY config/plugins/ /root/.config/cursor/plugins/
RUN mkdir -p /root/.config/cursor/plugins && \
    chmod -R 755 /root/.config/cursor

# ---- 6. OpenCode 配置文件（可选参考） ----
COPY config/opencode.json /root/.config/opencode/opencode.json 2>/dev/null || true

# ---- 7. 官方 Cursor 安装 ----
RUN curl https://cursor.com/install -fsS | bash
ENV PATH="/root/.local/bin:${PATH}"

# ---- 8. 工作目录与日志 ----
WORKDIR /workspace
RUN mkdir -p /workspace/.logs && chmod 777 /workspace/.logs

# ---- 9. 运行时环境变量 ----
# 这些会在启动时通过 docker-compose env_file 或 -e 注入
ENV DEBUG_FEISHU="" \
    LOG_LEVEL="info" \
    NODE_ENV="production"

ENTRYPOINT ["agent"]
