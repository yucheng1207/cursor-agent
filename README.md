# Cursor Headless CLI（容器化）

在服务器或 Docker 中运行 Cursor 的 Headless CLI，无 GUI，用于代码分析、重构、CI 等自动化任务。

- 官方文档：[Headless CLI](https://cursor.com/docs/cli/headless)
- API Key：[Cursor Dashboard → Cloud Agents → User API Keys](https://cursor.com/dashboard?tab=cloud-agents)

---

## 部署 Cursor 并支持飞书通信（推荐）

若希望 **部署后 Cursor 即支持与飞书机器人通信**，只需起一个服务 `feishu-bot`：

```bash
# 1. 配置环境变量
cp .env.example .env
# 编辑 .env，填入：CURSOR_API_KEY、FEISHU_APP_ID、FEISHU_APP_SECRET
# 可选：FEISHU_TRANSPORT=ws（长连接，无需公网 Webhook；飞书选「使用长连接接收事件」）

# 2. 安装依赖（feishu-agent-bridge 从 npm，须已发布 ≥1.2.0；见下方说明）
npm install

# 3. 构建并启动（只起 feishu-bot；构建 context 为 cursor-agent 目录）
docker compose build
docker compose up -d feishu-bot

# 4. 在飞书开放平台配置
#    - http 模式：请求 URL → http://<公网或 ngrok>:8080/webhook/feishu，选「发送到开发者服务器」
#    - ws 模式：选「使用长连接接收事件」，无需填请求地址
#    订阅事件：im.message.receive_v1 等
```

之后在飞书中 @ 机器人发消息，即由 Cursor 处理并回复。查看日志：`docker compose logs -f feishu-bot`。

> **依赖 npm**：`feishu-agent-bridge` 需已发布到 npm（当前 `package.json` 为 `^1.2.0`）。请先在 [`feishu-agent-bridge`](https://github.com/yucheng1207/feishu-agent-bridge) 仓库执行 `npm publish`，再在本目录 `npm install`。若发布后 `npm ci` 报 integrity 不匹配，在本目录重新执行一次 `npm install` 以更新 `package-lock.json`。

---

## 快速开始（仅 CLI，不接飞书）

### 1. 配置 API Key

```bash
cp .env.example .env
# 编辑 .env，填入 CURSOR_API_KEY
```

### 2. 构建镜像

本机可用 Podman、远程可用 Docker，命令一致（把 `docker` 换成 `podman` 即可）：

```bash
docker compose build
# 或本机使用 Podman 时：
podman compose build
```

### 3. 运行示例

**仅检查版本（验证安装）：**

```bash
docker compose run --rm cursor-headless --version
```

**非交互执行一条指令（只读，输出到终端）：**

```bash
docker compose run --rm cursor-headless -p --trust --mode ask "What does this project do?"
```

**非交互并允许改文件（例如写 summary.txt）：**

```bash
docker compose run --rm cursor-headless -p --trust --force "Review this codebase and write a short summary to summary.txt"
```

---

## 使用方式

### 通过 docker compose（推荐）

当前目录会挂载到容器内 `/workspace`，在项目根下执行：

```bash
# 只读分析（--trust 表示信任工作区，非交互时必需）
docker compose run --rm cursor-headless -p --trust --mode ask "你的问题或任务"

# 允许修改文件（脚本/自动化时用）
docker compose run --rm cursor-headless -p --trust --force "你的任务，例如：Refactor src/foo.js"
```

### 便捷脚本 `run-headless.sh`

```bash
chmod +x run-headless.sh   # 首次使用
./run-headless.sh "你的问题或任务"                    # 只读
CURSOR_FORCE=1 ./run-headless.sh "修改代码的任务"    # 允许改文件
```

脚本会自动加载 `.env` 中的 `CURSOR_API_KEY`；**本机**若已安装 Podman 会优先用 `podman compose`，否则用 `docker compose`，远程部署直接使用 `docker compose` 即可。

### 通过 docker run

```bash
docker run --rm -e CURSOR_API_KEY="$CURSOR_API_KEY" \
  -v "$(pwd)/你的项目:/workspace" \
  cursor-headless:latest -p --force "你的 prompt"
```

### 常用参数

| 参数 | 说明 |
|------|------|
| `-p` / `--print` | 非交互模式，输出到 stdout |
| `--force` / `--yolo` | 允许直接修改文件 |
| `--mode ask` | 只读，不编辑文件 |
| `--output-format text` | 纯文本（默认） |
| `--output-format json` | 结构化 JSON |

---

## 规则与上下文

- 项目根目录的 `AGENTS.md`、`CLAUDE.md` 会被自动作为规则。
- `.cursor/rules` 下的规则会按配置加载。
- 确保要分析的代码在挂载的目录内（默认即本仓库根目录）。

---

## 企业功能迁移与文档

本项目支持从 `agent` 项目（OpenCode）迁移企业级功能。详见 [`docs/`](./docs/) 目录：

### 📚 文档导航

| 文档 | 用途 |
|------|------|
| [`docs/migration/`](./docs/migration/) | 迁移指南 - OpenCode 容器化功能迁移策略 |
| [`docs/migration/MIGRATION.md`](./docs/migration/MIGRATION.md) | 完整迁移方案（方案 A/B）、检查清单、FAQ |
| [`docs/migration/MIGRATION-OVERVIEW.md`](./docs/migration/MIGRATION-OVERVIEW.md) | 迁移文档导航和快速参考 |
| [`docs/feishu/`](./docs/feishu/) | 飞书集成指南 |
| [`docs/feishu/FEISHU-INTEGRATION.md`](./docs/feishu/FEISHU-INTEGRATION.md) | 飞书集成完整指南（快速开始、配置详解、使用示例） |
| [`docs/feishu/FEISHU-INTEGRATION-SUMMARY.md`](./docs/feishu/FEISHU-INTEGRATION-SUMMARY.md) | 飞书集成完成总结（文件检查清单、安全措施、性能指标） |
| [`docs/feishu/FEISHU_NODEJS_INTEGRATION.md`](./docs/feishu/FEISHU_NODEJS_INTEGRATION.md) | feishu-agent-bridge npm 包 Node.js 集成指南（WS/HTTP、与 Python 版对比） |

> 文档放置约定：除根目录 `README.md` 外，**新增文档请放在 `docs/`**（见 [`docs/README.md`](./docs/README.md)）。

### 快速导航

- **首次使用**：[快速开始](#快速开始) (本页)
- **了解迁移方案**：[`docs/migration/MIGRATION-OVERVIEW.md`](./docs/migration/MIGRATION-OVERVIEW.md)
- **实施迁移**：[`docs/migration/MIGRATION.md`](./docs/migration/MIGRATION.md)
- **飞书集成**：[`docs/feishu/FEISHU-INTEGRATION.md`](./docs/feishu/FEISHU-INTEGRATION.md)
- **Node.js + feishu-agent-bridge**：[`docs/feishu/FEISHU_NODEJS_INTEGRATION.md`](./docs/feishu/FEISHU_NODEJS_INTEGRATION.md)

---

## 安全与合规

- 不要将 `CURSOR_API_KEY` 写进 Dockerfile 或代码库；仅通过 `.env` 或 CI secrets 注入。
- 请求会发往 Cursor 云端，请确认网络与公司策略允许。
- 使用按 Cursor 计费规则，详见 Dashboard。
