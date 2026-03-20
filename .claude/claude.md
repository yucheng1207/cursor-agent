# CLAUDE.md - Cursor Headless Container Project Guide

This file provides guidance to Claude Code when working with this `cursor-agent` repository.

## Project Overview

**cursor-agent** 是一个轻量级、临时任务型的 Cursor Headless CLI 容器化解决方案，用于：

- 本地 AI 代码分析（只读或允许修改）
- CI/CD 管道中的自动代码审查与重构
- 批量代码处理任务
- 与企业内部工具集成

**对标项目**：`../agent` (OpenCode 容器化，企业级长期服务)

---

## Quick Start for AI Agents

### 本项目的关键文件

| 文件 | 用途 |
|------|------|
| `Dockerfile` | 镜像构建（Ubuntu 22.04 + Cursor 官方脚本） |
| `docker-compose.yml` | 容器编排（支持 env_file 加载） |
| `run-headless.sh` | 便捷脚本（Podman/Docker 双引擎检测） |
| `docs/migration/MIGRATION.md` | **[重要]** OpenCode 功能迁移指南 |
| `docs/migration/MIGRATION-OVERVIEW.md` | 迁移文档导航和快速参考 |
| `docs/feishu/FEISHU-INTEGRATION.md` | 飞书集成使用指南 |
| `docs/feishu/FEISHU_NODEJS_INTEGRATION.md` | feishu-agent-bridge npm / Node.js 集成（WS、环境变量） |
| `docs/README.md` | 文档目录约定（新增 `.md` 放 `docs/`，勿堆根目录） |
| `docs/INDEX.md` | 文档中心（所有文档导航）⭐ |
| `.env.example` | 环境变量模板 |
| `README.md` | 用户文档 |
| `.claude/claude.md` | 本文件（AI 代理指导） |

### 开发工作流

```bash
# 0. 查看文档导航（首先）
cat docs/INDEX.md

# 1. 读取迁移指南
cat docs/migration/MIGRATION.md

# 2. 查看现有配置
ls -la config/       # (迁移后会存在)
cat .env.example

# 3. 构建镜像
docker build -t cursor-headless:test .

# 4. 测试功能
./run-headless.sh "What does this project do?"

# 5. 允许文件修改
CURSOR_FORCE=1 ./run-headless.sh "Add comments to main.py"
```

---

## Architecture & Design Principles

### 容器设计特性

1. **一次性运行**（临时容器）
   - 每次任务创建新容器，完成后 `--rm` 自动删除
   - 不支持 SSH 后台登录、长期会话

2. **单进程模式**（违反单进程 = 违反容器设计）
   - ENTRYPOINT = `agent` 命令
   - 无 Supervisord、无 sshd
   - 简化调试与日志采集

3. **工作目录挂载**（卷映射）
   - `/workspace` 目录 = 项目根目录
   - 可选：只读 (`-v $(pwd):/workspace:ro`) 或读写

4. **环境变量注入**（运行时配置）
   - `.env` 通过 `env_file` 加载
   - CLI 参数可覆盖 env
   - 无配置文件 bake-in

### 与 OpenCode (agent) 的区别

| 方面 | cursor-agent | agent (OpenCode) |
|------|-------------|-----------------|
| **基础镜像** | Ubuntu 22.04 | AlmaLinux + Alpine |
| **生命周期** | 秒级（临时） | 小时级（服务） |
| **进程管理** | 单进程 | Supervisord + sshd + nscd |
| **存储** | /workspace (临时) | /opt/opencode (ceph 持久化) |
| **部署环境** | 本地 + CI/CD | Kubernetes (Captain PaaS) |
| **配置方式** | 环境变量 | bake-in + env vars |

---

## 迁移状态与任务

### ✅ 已完成

- [x] 迁移分析文档：`MIGRATION.md` 已生成
- [x] README 更新：添加迁移指南链接
- [x] 本文件：AI 代理指导

### 🔄 进行中（方案 A - 最小化迁移）

| 任务 | 优先级 | 状态 |
|------|-------|------|
| 复制 `config/npmrc` 到 `config/` | 🔴 高 | 待执行 |
| 复制 `config/pip.conf` 到 `config/` | 🔴 高 | 待执行 |
| 更新 Dockerfile：添加工具链 | 🔴 高 | 待执行 |
| 更新 .env.example：企业 env vars | 🔴 高 | 待执行 |
| 更新 docker-compose.yml | 🔴 高 | 待执行 |
| 更新 run-headless.sh：env 加载逻辑 | 🔴 高 | 待执行 |
| 完整测试 | 🔴 高 | 待执行 |
| Git commit | 🔴 高 | 待执行 |

### 📋 可选（方案 B - 完整迁移）

| 任务 | 优先级 | 说明 |
|------|-------|------|
| 复制飞书插件配置 | 🟡 中 | 需 FEISHU_APP_ID/SECRET |
| 添加 Node.js 支持 | 🟡 中 | 支持 npm 包依赖 |
| 结构化日志 | 🟡 中 | JSON 格式输出 |
| 多平台镜像构建 | 🟡 中 | buildx 多架构支持 |

---

## Common AI Agent Tasks

### Task 1: 实施方案 A（最小化迁移）

**触发词**：`migrate configs from agent` / `add enterprise configs` / `update dockerfile for enterprise`

**步骤**：
1. 读取 `docs/migration/MIGRATION.md` 中的"方案 A"章节
2. 按"迁移检查清单"执行 6 个步骤
3. 运行"测试迁移"中的命令验证
4. 提交 commit：`feat: migrate OpenCode configs (npmrc, pip.conf, env vars)`

**关键文件**：
- 源：`../agent/config/npmrc` + `../agent/config/pip.conf`
- 目标：`cursor-agent/config/npmrc` + `cursor-agent/config/pip.conf`
- 文档：`docs/migration/MIGRATION.md`

**验证标准**：
```bash
✅ config/npmrc 存在且内容有效
✅ config/pip.conf 存在且内容有效
✅ Dockerfile 包含 jq/ripgrep/python3.11
✅ docker build -t cursor-headless:v2 . 成功
✅ docker run cursor-headless:v2 agent --version 返回版本号
✅ ./run-headless.sh "test" 成功执行
```

### Task 2: 实施方案 B（完整迁移）

**触发词**：`complete migration` / `add feishu support` / `enable nodejs`

**步骤**：
1. 完成任务 1（方案 A）
2. 读取 `docs/migration/MIGRATION.md` 中的"方案 B"章节
3. 添加飞书配置、Node.js、日志目录
4. 更新 `.env.example` 中的 FEISHU_* vars
5. 提交 commit：`feat: complete OpenCode feature migration (feishu, nodejs, logging)`

**关键文件**：
- 源：`../agent/config/plugins/feishu.json`
- 目标：`cursor-agent/config/plugins/feishu.json`
- 文档：`docs/feishu/FEISHU-INTEGRATION.md`

### Task 3: 文档维护

**触发词**：`update MIGRATION.md` / `fix migration docs` / `add migration faq`

**注意**：
- `docs/migration/MIGRATION.md` 是单一信息源（SSOT）
- 更新后需同步 `.env.example` 和 `README.md`
- 版本历史记录在文件末尾

---

## 环境变量系统

### 现有变量（来自 .env.example）

```bash
CURSOR_API_KEY=sk-proj-xxx    # 必需：Cursor Cloud Agent API Key
```

### 新增变量（迁移后）

**企业镜像源**（可选）：
```bash
# npm 镜像会通过 config/npmrc 自动加载
# PyPI 源会通过 config/pip.conf 自动加载
# 无需在 .env 中重复
```

**飞书集成**（可选，方案 B）：
```bash
FEISHU_APP_ID=cli_xxxx
FEISHU_APP_SECRET=xxxxx
```

**代理配置**（可选）：
```bash
HTTP_PROXY=http://proxy.company.com:8080
HTTPS_PROXY=http://proxy.company.com:8080
NO_PROXY=localhost,127.0.0.1,*.company.com
```

**日志级别**（可选）：
```bash
LOG_LEVEL=info              # info / debug / warn / error
```

### 环境变量加载顺序

1. `.env` 文件（docker-compose env_file）
2. CLI 参数（`docker run -e VAR=value`）
3. Dockerfile ENV（最低优先级）

---

## 故障排查

### 问题 1：Dockerfile 构建失败

```bash
# 症状：docker build 报错 E: Unable to locate package
# 原因：镜像 apt 源不可用
# 解决：
docker build --no-cache -t cursor-headless:v2 .
# 或检查网络 / 代理设置
```

### 问题 2：内部镜像源无法访问

```bash
# 症状：npm install 报错 404
# 原因：npmrc 中的 URL 无效或网络无法访问
# 调试：
docker run -it cursor-headless:v2 /bin/bash
npm config get registry
curl https://your-npm-mirror.com/some-package
```

### 问题 3：run-headless.sh 脚本错误

```bash
# 症状：./run-headless.sh: permission denied
# 原因：脚本无执行权限
# 解决：
chmod +x run-headless.sh
```

### 问题 4：容器内 Cursor 执行失败

```bash
# 症状：CURSOR_API_KEY 无效 或 agent 命令不存在
# 调试：
docker run -e CURSOR_API_KEY=xxx cursor-headless:v2 agent --version
# 检查官方文档：https://cursor.com/docs/cli/headless
```

---

## 最佳实践

### ✅ 推荐做法

1. **始终使用 `--rm`**：避免容器堆积
   ```bash
   docker compose run --rm cursor-headless "prompt"
   ```

2. **使用 `.env` 管理敏感信息**
   ```bash
   # ✅ 好的做法
   docker-compose run -e $(cat .env)

   # ❌ 不好的做法
   docker run -e CURSOR_API_KEY=sk-proj-xxx
   ```

3. **为 CI/CD 构建指定 tag**
   ```bash
   docker build -t cursor-headless:$CI_COMMIT_SHA .
   ```

4. **定期测试迁移功能**
   ```bash
   npm test              # 如有测试脚本
   ./run-headless.sh --test  # 如实现测试模式
   ```

### ❌ 避免做法

1. **不要将 API Key 写入 Dockerfile**
   ```dockerfile
   # ❌ 不要这样做
   ENV CURSOR_API_KEY=sk-proj-xxx
   ```

2. **不要在容器内安装非必需的工具**
   - 增加镜像体积
   - 增加安全面
   - 违反单进程原则

3. **不要依赖容器的文件持久化**
   ```bash
   # ❌ 输出会在 --rm 时删除
   docker compose run --rm cursor-headless "write /output.txt"

   # ✅ 使用挂载目录
   docker compose run -v $(pwd)/output:/workspace/output cursor-headless "write /workspace/output/result.txt"
   ```

---

## 性能优化建议

### 镜像大小

当前：~450MB（方案 A）/ ~550MB（方案 B）

**压缩技巧**：
1. 多阶段构建（如需要）
2. 清理 apt 缓存：`apt-get clean && rm -rf /var/lib/apt/lists/*`
3. 删除不用的工具（如不需要 Node.js）

### 构建速度

**首次构建**：~5-10 分钟（下载 packages）
**后续构建**：<1 分钟（镜像缓存命中）

**加速技巧**：
```bash
# 使用构建缓存
docker build --cache-from cursor-headless:latest .

# 使用 buildkit（更好的缓存策略）
DOCKER_BUILDKIT=1 docker build .
```

---

## 安全考虑

### API Key 管理

- ✅ 使用 `.env` (gitignored)
- ✅ 使用 CI/CD secrets（GitLab/GitHub）
- ✅ 不同环境使用不同 key（dev/staging/prod）
- ❌ 不要提交 .env 到 Git

### 网络安全

- ✅ 内部镜像源 = 信任的自签证书
- ✅ 使用代理时验证 SSL
- ❌ 不要禁用 SSL 验证（`-k` 标志）

### 容器隔离

- ✅ 挂载目录时使用 `:ro`（只读）分析敏感代码
- ✅ 未必要时不开放 `-v` 权限
- ❌ 不要以 root 身份运行容器中的任意代码

---

## 相关文档与资源

### 内部文档

- `docs/INDEX.md`：文档中心导航（**首先阅读**）⭐
- `docs/migration/MIGRATION.md`：完整迁移指南（**必读**）
- `docs/migration/MIGRATION-OVERVIEW.md`：迁移概况和快速参考
- `docs/feishu/FEISHU-INTEGRATION.md`：飞书集成使用指南
- `docs/feishu/FEISHU_NODEJS_INTEGRATION.md`：feishu-agent-bridge npm / Node 集成
- `docs/feishu/FEISHU-INTEGRATION-SUMMARY.md`：飞书集成完成总结
- `docs/README.md`：文档放置约定（新增文档勿放根目录）
- `README.md`：用户文档
- `../agent/`：OpenCode 参考项目
- `../agent-server/CLAUDE.md`：支付代理示例（AI 代理架构参考）

### 外部资源

- [Cursor CLI 文档](https://cursor.com/docs/cli/headless)
- [Cursor Dashboard](https://cursor.com/dashboard?tab=cloud-agents)
- [Docker 最佳实践](https://docs.docker.com/develop/dev-best-practices/)
- [docker-compose 参考](https://docs.docker.com/compose/compose-file/)

---

## 版本历史

| 版本 | 日期 | 变更 |
|------|------|------|
| v1.1 | 2026-03-20 | 文档：`FEISHU_NODEJS_INTEGRATION` 迁至 `docs/feishu/`，补充 `docs/README.md` |
| v1.0 | 2026-03-18 | 初始创建（配合 MIGRATION.md） |

---

**最后更新**：2026-03-18
**用途**：AI 代理工作指导
**状态**：活跃
