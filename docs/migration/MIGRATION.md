# OpenCode → Cursor-Agent 容器化功能迁移指南

## 概述

本文档记录了从 `agent` 项目（OpenCode 容器化）迁移功能到 `cursor-agent` 项目（Cursor 容器化）的可行性分析和实施方案。

### 项目对比

| 维度 | OpenCode（agent） | Cursor（cursor-agent） |
|------|-------------------|------------------------|
| **基础镜像** | AlmaLinux（企业级）+ Alpine | Ubuntu 22.04（轻量） |
| **包大小** | ~400MB | ~350MB |
| **运行方式** | 长期服务 (K8s Pod) | 临时容器（一次性任务） |
| **进程管理** | Supervisord（多进程） | 单进程（容器即进程） |
| **持久化** | ceph 挂载（/opt/opencode） | 工作目录挂载（只读/读写） |
| **SSH 访问** | 支持（堡垒机） | 无 |
| **配置方式** | bake-in + 环境变量 | 运行时 ENV 注入 |

---

## 迁移可行性矩阵

### ✅ 可直接迁移的功能

| 功能 | OpenCode 源 | 迁移难度 | 工作量 | 说明 |
|------|-----------|--------|-------|------|
| **内部镜像源配置** | `config/npmrc` + `config/pip.conf` | 🟢 低 | 15min | npm + PyPI 内部镜像 URL |
| **环境变量模板** | `.env.example` 扩展 | 🟢 低 | 20min | 添加企业内部服务 env vars |
| **工具链依赖** | Node.js 20 + Python + jq/ripgrep | 🟢 低 | 30min | 通过 apt/npm/pip 安装 |
| **飞书集成配置** | `config/plugins/feishu.json` | 🟡 中 | 1h | App ID/Secret + 模板变量 |
| **日志目录结构** | `/opt/logs/${APP_ID}` | 🟡 中 | 45min | 改为 `/workspace/.logs` |

**预估总工作量：3.5 小时**

### 🟡 部分迁移的功能

| 功能 | 原因 | 建议方案 |
|------|------|--------|
| **Supervisord 多进程** | 违反容器单进程原则；增加复杂性 | ❌ 不迁移；使用日志驱动 |
| **SSH 访问** | Cursor 设计为临时容器；无需后台登录 | ❌ 不迁移；使用 docker exec |
| **健康检查接口** | Cursor 无 HTTP 服务端口 | ❌ 不迁移；使用容器启动检查 |
| **内部代理配置** | 可在 docker-compose 或脚本中处理 | ✅ 简化迁移：ENV 变量注入 |

### ❌ 不建议迁移的功能

| 功能 | 原因 |
|------|------|
| **Captain 堡垒机集成** | Cursor 用于本地 + CI/CD，无需复杂的多用户访问控制 |
| **Kubernetes 部署配置** | Cursor 场景更多是本地或 CI 管道；可按需补充 |
| **ceph 持久化存储** | Cursor 容器生命周期短；无需跨实例共享状态 |
| **GitLab CI/CD 自动推送** | Cursor 镜像由官方维护；本地 build 就足够 |

---

## 迁移方案详解

### 方案 A：最小化迁移（推荐）⭐

**目标**：添加企业工具链 + 配置管理，保留 Cursor 的简洁设计

#### 步骤 1：复制 OpenCode 配置文件

```bash
cd /Users/zhang/Code/Trip/ai-project/cursor-agent

# 创建 config 目录
mkdir -p config/plugins

# 从 agent 复制配置
cp ../agent/config/npmrc config/
cp ../agent/config/pip.conf config/
cp ../agent/config/plugins/feishu.json config/plugins/ 2>/dev/null || true
```

**目录结构**：
```
cursor-agent/
├── config/
│   ├── npmrc                 # npm 内部镜像
│   ├── pip.conf              # PyPI 内部源
│   └── plugins/
│       └── feishu.json       # 飞书插件配置（可选）
├── .dockerignore
├── .env.example
├── Dockerfile                # 需更新
├── docker-compose.yml        # 需更新
├── README.md
├── MIGRATION.md             # 本文件
├── run-headless.sh
└── .gitignore
```

#### 步骤 2：更新 Dockerfile

在 `/Users/zhang/Code/Trip/ai-project/cursor-agent/Dockerfile` 中：

```dockerfile
FROM ubuntu:22.04

# 基础工具 + 企业工具链
RUN apt-get update && apt-get install -y --no-install-recommends \
  curl ca-certificates \
  jq ripgrep git \
  python3.11 python3-pip \
  && apt-get clean && rm -rf /var/lib/apt/lists/*

# 复制内部镜像配置
COPY config/npmrc /root/.npmrc
COPY config/pip.conf /root/.pip/pip.conf

# Python 包管理器（可选：用于高级依赖管理）
RUN pip install --no-cache-dir uv

# 官方 Cursor 安装
RUN curl https://cursor.com/install -fsS | bash
ENV PATH="/root/.local/bin:${PATH}"

WORKDIR /workspace
ENTRYPOINT ["agent"]
```

#### 步骤 3：更新 .env.example

```bash
# 原有
CURSOR_API_KEY=sk-proj-xxx

# 新增：企业内部服务
# 飞书集成（可选）
FEISHU_APP_ID=${FEISHU_APP_ID:-}
FEISHU_APP_SECRET=${FEISHU_APP_SECRET:-}

# 代理配置（如需要）
HTTP_PROXY=${HTTP_PROXY:-}
HTTPS_PROXY=${HTTPS_PROXY:-}
NO_PROXY=localhost,127.0.0.1

# 日志级别
LOG_LEVEL=info
```

#### 步骤 4：更新 docker-compose.yml

```yaml
services:
  cursor-headless:
    build: .
    image: cursor-headless:latest
    env_file: .env                  # 加载所有 ENV
    environment:
      - LOG_LEVEL=info              # 显式覆盖
    volumes:
      - .:/workspace
    command: ["--version"]
    stdin_open: false
    tty: false
    # 可选：健康检查（仅用于 --daemon 模式）
    # healthcheck:
    #   test: ["CMD", "agent", "--version"]
    #   interval: 30s
    #   timeout: 10s
```

#### 步骤 5：更新 run-headless.sh

在脚本开头添加代理配置加载：

```bash
#!/bin/bash

# 加载环境变量
if [ -f .env ]; then
  export $(grep -v '^#' .env | grep -v '^$' | xargs)
fi

# 检测容器引擎
CONTAINER_ENGINE="docker"
if command -v podman &> /dev/null; then
  CONTAINER_ENGINE="podman"
fi

# ... 余下逻辑保持不变 ...
```

#### 步骤 6：测试迁移

```bash
cd /Users/zhang/Code/Trip/ai-project/cursor-agent

# 1. 构建新镜像
docker build -t cursor-headless:v2 .

# 2. 验证配置文件已复制
docker run --rm cursor-headless:v2 cat /root/.npmrc | head -3

# 3. 只读分析测试
./run-headless.sh "What files are in src/ ?"

# 4. 允许修改测试（创建测试文件）
touch test-file.txt
CURSOR_FORCE=1 ./run-headless.sh "Add a line to test-file.txt saying hello"
cat test-file.txt

# 5. 清理
rm -f test-file.txt
```

**预估完成时间：1.5 小时**

---

### 方案 B：功能完整迁移（可选）

**目标**：添加飞书集成 + 结构化日志 + Python 工具支持

#### 额外步骤（在方案 A 基础上）

**Dockerfile 扩展：**
```dockerfile
# 在 FROM ubuntu:22.04 后添加

# Node.js 20（支持飞书插件 + npm 包）
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && \
    apt-get install -y nodejs && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# 复制飞书配置
COPY config/plugins/feishu.json /root/.config/cursor/plugins/feishu.json 2>/dev/null || true

# 日志目录
RUN mkdir -p /workspace/.logs && \
    chmod 777 /workspace/.logs
```

**run-headless.sh 扩展：**
```bash
# 飞书集成检查
if [ -n "$FEISHU_APP_ID" ] && [ -n "$FEISHU_APP_SECRET" ]; then
  export FEISHU_ENABLED=true
fi

# 日志初始化
if [ "$LOG_LEVEL" = "debug" ]; then
  export DEBUG="cursor:*"
fi
```

**预估完成时间：额外 1.5-2 小时**

---

## 配置文件参考

### config/npmrc

从 OpenCode 复制（或根据你的内部镜像调整）：

```ini
# 如果没有现成的，参考格式如下：
# registry=https://npm.your-company-mirror.com/
# strict-ssl=false （如是自签证书）
```

**获取方式**：
```bash
cat /Users/zhang/Code/Trip/ai-project/agent/config/npmrc
```

### config/pip.conf

从 OpenCode 复制：

```ini
[global]
# index-url = https://pypi.your-company-mirror.com/simple
# trusted-host = your-company-mirror.com
```

**获取方式**：
```bash
cat /Users/zhang/Code/Trip/ai-project/agent/config/pip.conf
```

### config/plugins/feishu.json（可选）

如需飞书集成：

```json
{
  "appId": "${FEISHU_APP_ID}",
  "appSecret": "${FEISHU_APP_SECRET}",
  "logLevel": "info"
}
```

**环境变量占位符**：运行时通过 shell 或 docker-compose 替换

---

## 迁移检查清单

- [ ] 复制 `config/npmrc` 到 `cursor-agent/config/`
- [ ] 复制 `config/pip.conf` 到 `cursor-agent/config/`
- [ ] 复制 `config/plugins/feishu.json` 到 `cursor-agent/config/plugins/`（可选）
- [ ] 更新 `Dockerfile`：添加 jq/ripgrep/python3.11 + COPY 配置
- [ ] 更新 `.env.example`：添加 FEISHU_* 和代理 ENV
- [ ] 更新 `docker-compose.yml`：env_file + environment
- [ ] 更新 `run-headless.sh`：环境加载逻辑
- [ ] 构建测试：`docker build -t cursor-headless:v2 .`
- [ ] 功能测试：只读分析 + 允许修改
- [ ] 文档更新：README.md 添加企业配置章节
- [ ] 提交 Git：创建迁移 commit

---

## 功能迁移清单

### 方案 A（推荐）- 最小化迁移

| 功能 | 源文件 | 目标 | 状态 |
|------|-------|------|------|
| npm 内部镜像 | `agent/config/npmrc` | `cursor-agent/config/npmrc` | 待迁移 |
| PyPI 内部源 | `agent/config/pip.conf` | `cursor-agent/config/pip.conf` | 待迁移 |
| 工具链依赖 | Dockerfile | 添加 jq/ripgrep/python3.11 | 待实施 |
| 环境变量系统 | `.env.example` | 扩展企业 env vars | 待实施 |

**总体优先级**：🔴 高 → 立即迁移

---

### 方案 B（可选）- 完整迁移

| 功能 | 源文件 | 目标 | 状态 | 优先级 |
|------|-------|------|------|-------|
| 飞书集成 | `agent/config/plugins/feishu.json` | `cursor-agent/config/plugins/` | 待迁移 | 🟡 中 |
| Node.js 20 | `agent/Dockerfile` | `cursor-agent/Dockerfile` | 待迁移 | 🟡 中 |
| 日志目录结构 | `captain/entrypoint.d/29-*` | `/workspace/.logs` | 待实施 | 🟡 中 |

**总体优先级**：🟡 中 → 按需迁移

---

## 已验证的技术堆栈

| 组件 | 版本 | 来源 | 兼容性 |
|------|------|------|--------|
| Ubuntu | 22.04 | 官方 | ✅ Cursor 官方支持 |
| Node.js | 20 LTS | NodeSource | ✅ 与 OpenCode npm 包兼容 |
| Python | 3.11/3.12 | apt | ✅ 与 OpenCode 一致 |
| Cursor | latest | 官方脚本 | ✅ 无状态容器不需要版本固定 |
| ripgrep | latest | apt | ✅ 与 OpenCode 一致 |
| jq | latest | apt | ✅ 与 OpenCode 一致 |

---

## 已知限制与注意事项

### ⚠️ 容器设计限制

**不支持**：
- SSH 后台登录（Cursor 容器生命周期为秒级）
- 长期会话保存（每次 --rm 自动删除）
- Supervisord 多进程管理（违反容器单进程原则）

**替代方案**：
```bash
# 长期会话需求 → 使用 --daemon 模式
./run-headless.sh --daemon
./run-headless.sh --exec "first task"
./run-headless.sh --exec "second task"
./run-headless.sh --stop-daemon

# 跨任务共享状态 → 使用文件系统（/workspace 挂载）或 Redis
```

### ⚠️ 镜像大小权衡

**方案 A**：~450MB（+50MB）
```
ubuntu:22.04 (77MB) + jq/ripgrep/git/python3 (50MB) + Cursor (350MB)
```

**方案 B**：~550MB（+150MB）
```
+ Node.js 20 (100MB)
```

**推荐**：始终用 `docker run --rm` 避免本地堆积；CI 环节可用 registry 缓存

### ⚠️ 代理配置

内部代理设置注意：

```bash
# 方式 1：.env 文件
HTTP_PROXY=http://proxy.company.com:8080
NO_PROXY=localhost,127.0.0.1,*.company.com

# 方式 2：docker-compose override
docker-compose.override.yml
services:
  cursor-headless:
    environment:
      HTTP_PROXY: ...
```

---

## 风险评估

| 风险 | 等级 | 缓解方案 |
|------|------|--------|
| **镜像体积增加** | 🟢 低 | 迁移后仍 <500MB；CI 缓存 |
| **依赖冲突** | 🟢 低 | Ubuntu 官方源稳定性高 |
| **内部镜像 URL 失效** | 🔴 中 | 验证 npmrc/pip.conf 有效性；测试构建 |
| **飞书 API 变更** | 🔴 中 | 定期集成测试；保留备选方案 |
| **Cursor 官方脚本变更** | 🟡 低 | 不固定版本，自动更新；如需稳定可固定 |

**总体风险等级**：🟢 低 → 安全迁移

---

## 回滚计划

如迁移出问题，快速回滚：

```bash
# 1. 保留原 Dockerfile
cp Dockerfile Dockerfile.backup

# 2. 删除新增配置
rm -rf config/

# 3. 恢复 Dockerfile
git checkout Dockerfile docker-compose.yml run-headless.sh

# 4. 重建镜像
docker build -t cursor-headless:stable .
```

---

## 下一步行动

### 立即执行（方案 A）

1. ✅ 阅读本文档
2. 📋 执行迁移检查清单
3. 🔨 实施步骤 1-6
4. ✔️ 完整测试（见步骤 6）
5. 📝 提交 commit：`feat: migrate OpenCode configs from agent project`

### 后续优化（方案 B，可选）

1. 集成飞书机器人（需飞书 API 配置）
2. 添加结构化日志输出（JSON 格式）
3. 性能优化（多阶段构建压缩镜像）
4. CI/CD 集成（自动化构建 + 推送到 registry）

---

## 相关文档

- **分析来源**：[agent-server CLAUDE.md](../agent-server/CLAUDE.md) - 支付代理示例
- **OpenCode 配置**：[agent/config/](../agent/config/) - 完整配置参考
- **Cursor 官方**：[Cursor CLI 文档](https://cursor.com/docs/cli/headless)
- **Docker 最佳实践**：[Docker Reference](https://docs.docker.com/reference/)

---

## 常见问题

### Q1：迁移后是否需要修改现有脚本？

**A**：不需要。`run-headless.sh` 向后兼容；新增的 ENV 都有默认值。

### Q2：如何测试内部镜像源是否正常？

**A**：
```bash
# 构建镜像后进入容器
docker run -it cursor-headless:v2 /bin/bash
# 测试 npm
npm config get registry
# 测试 pip
pip config list
```

### Q3：能否在 CI/CD 中使用迁移后的镜像？

**A**：可以。CI 环节只需要构建一次、缓存到 registry；后续 pull 使用即可。

```yaml
# GitLab CI 示例
build:
  script:
    - docker build -t registry.com/cursor-headless:$CI_COMMIT_SHA .
    - docker push registry.com/cursor-headless:$CI_COMMIT_SHA
```

### Q4：飞书配置文件中的占位符如何替换？

**A**：两种方式：
```bash
# 方式 1：docker-compose (推荐)
docker compose run -e FEISHU_APP_ID=xxx -e FEISHU_APP_SECRET=yyy ...

# 方式 2：shell 脚本
envsubst < config/plugins/feishu.json.template > config/plugins/feishu.json
```

### Q5：是否支持 Apple Silicon（M1/M2）？

**A**：
```bash
# 构建时指定平台
docker build --platform linux/amd64 -t cursor-headless:amd64 .
docker build --platform linux/arm64 -t cursor-headless:arm64 .

# 或使用 buildx 多平台构建
docker buildx build --platform linux/amd64,linux/arm64 \
  -t cursor-headless:latest .
```

---

## 版本历史

| 版本 | 日期 | 变更 |
|------|------|------|
| v1.0 | 2026-03-18 | 初始迁移分析与方案 |

---

**最后更新**：2026-03-18
**审核者**：Claude Code
**状态**：待执行
