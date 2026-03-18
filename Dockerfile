# Cursor Headless CLI - 无 GUI，仅 CLI 能力，适合 CI/自动化
# 文档: https://cursor.com/docs/cli/headless
FROM ubuntu:22.04

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN curl https://cursor.com/install -fsS | bash
ENV PATH="/root/.local/bin:${PATH}"

# API Key 运行时通过 -e CURSOR_API_KEY 或 docker-compose env 注入，不要写死在镜像里
WORKDIR /workspace
ENTRYPOINT ["agent"]
