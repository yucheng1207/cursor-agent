# Cursor Headless Agent

轻量级容器化解决方案，用于在 Docker 中运行 [Cursor](https://cursor.com) Headless CLI，并支持可选的飞书集成以便团队协作。

**应用场景：**
- 🔍 CI/CD 流程中的自动代码分析和审查
- 🤖 批量代码处理任务
- 💬 飞书/Lark 集成与团队协作
- 🚀 部署友好的无头执行

**功能特性：**
- ✅ 官方 Cursor CLI 支持
- ✅ 可选飞书机器人集成（WebSocket + HTTP 两种模式）
- ✅ 支持 Docker 和 Podman
- ✅ 简单的环境变量配置
- ✅ 只读或读写两种文件访问模式

---

## 快速开始

### 1. 前置条件

- Docker 或 Podman
- 从 [Cursor Dashboard](https://cursor.com/dashboard?tab=cloud-agents) 获取 API Key

### 2. 初始化

```bash
# 克隆并初始化
git clone <repo>
cd cursor-agent
cp .env.example .env

# 编辑 .env 文件，填入 CURSOR_API_KEY
nano .env
```

### 3. 测试安装

```bash
# 检查 Cursor 版本
docker compose run --rm cursor-headless --version

# 分析代码（只读）
docker compose run --rm cursor-headless -p --trust "这个项目的功能是什么？"

# 修改代码（带写入权限）
docker compose run --rm cursor-headless -p --trust --force "为所有函数添加文档字符串"
```

---

## 使用方式

### 方式一：npm 命令（推荐 - 新）

#### 单次分析

```bash
npm run cursor "你的提示语"
npm run cursor "What does this project do?"

# 允许文件修改
CURSOR_FORCE=1 npm run cursor "为所有函数添加文档字符串"
```

#### 常驻容器（多个任务）

```bash
# 启动
npm run cursor:daemon

# 执行任务
npm run cursor:exec "任务1"
npm run cursor:exec "任务2"

# 停止
npm run cursor:stop
```

#### 飞书机器人

```bash
# 启动飞书机器人服务
npm run feishu-bot

# 查看日志
npm run feishu-bot:logs

# 查看状态
npm run feishu-bot:status

# 停止服务
npm run feishu-bot:stop
```

### 方式二：docker compose（传统）

```bash
# 只读分析
docker compose run --rm cursor-headless -p --trust "你的提示语"

# 允许文件修改
docker compose run --rm cursor-headless -p --trust --force "你的修改任务"

# 启动飞书机器人
docker compose up -d feishu-bot
```

### 方式三：直接调用脚本（传统）

```bash
# 单次分析
bash scripts/cursor-headless.sh "你的提示语"

# 允许文件修改
CURSOR_FORCE=1 bash scripts/cursor-headless.sh "你的任务"

# 常驻容器
bash scripts/cursor-headless.sh --daemon
bash scripts/cursor-headless.sh --exec "任务"
bash scripts/cursor-headless.sh --stop
```

### 方式四：docker run

```bash
docker run --rm \
  -e CURSOR_API_KEY="your-key" \
  -v "$(pwd):/workspace" \
  cursor-headless:latest \
  -p --force "你的提示语"
```

### 常用选项和环境变量

#### Cursor CLI 选项

| 选项 | 说明 |
|------|------|
| `-p` `--print` | 非交互模式，输出到标准输出 |
| `--force` / `--yolo` | 允许直接修改文件 |
| `--mode ask` | 只读模式（仅分析） |
| `--output-format json` | 结构化 JSON 输出 |

#### npm 脚本环境变量

| 变量 | 说明 | 默认值 |
|------|------|--------|
| `CURSOR_API_KEY` | **必需**：Cursor Cloud Agent API Key | - |
| `CURSOR_FORCE` | 允许修改文件 | 未设置（只读模式） |
| `LOG_LEVEL` | 日志级别 | `info` |
| `FEISHU_APP_ID` | 飞书应用 ID（可选） | - |
| `FEISHU_APP_SECRET` | 飞书应用密钥（可选） | - |
| `FEISHU_TRANSPORT` | 飞书传输模式 | `ws`（WebSocket） |

---

## 飞书集成

### 快速开始

```bash
# 1. 配置环境
cp .env.example .env

# 2. 编辑 .env 填入必需的凭证
#    - CURSOR_API_KEY: 从 https://cursor.com/dashboard?tab=cloud-agents 获取
#    - FEISHU_APP_ID: 从 https://open.feishu.cn/app 获取
#    - FEISHU_APP_SECRET: 从飞书应用设置获取

# 3. 安装依赖
npm install

# 4. 启动飞书机器人
npm run feishu-bot
```

### 设置飞书应用

1. 前往 [飞书开放平台](https://open.feishu.cn/app)
2. 创建或选择你的机器人应用
3. 获取应用 ID 和密钥，填入 `.env` 文件
4. 在飞书设置中配置 Webhook 或选择长连接模式
5. 订阅 `im.message.receive_v1` 事件
6. 启动服务：`npm run feishu-bot`

### 使用飞书机器人

在飞书中提及机器人：
```
@cursor-bot 分析这段代码的性能问题
```

### 飞书管理命令

```bash
# 启动飞书机器人
npm run feishu-bot

# 查看实时日志
npm run feishu-bot:logs

# 查看服务状态
npm run feishu-bot:status

# 停止飞书机器人
npm run feishu-bot:stop
```

### 传输模式（可选）

在 `.env` 中设置：
```bash
# WebSocket 模式（默认，无需公网 Webhook）
FEISHU_TRANSPORT=ws

# HTTP 模式（需要公网 Webhook URL）
FEISHU_TRANSPORT=http

# 双模式（避免重复订阅事件）
FEISHU_TRANSPORT=both
```

---

## 环境变量

### 必需

```bash
# 从 https://cursor.com/dashboard?tab=cloud-agents 获取
CURSOR_API_KEY=your_cursor_api_key_here
```

### 可选：飞书集成

```bash
# 从 https://open.feishu.cn/app 获取
FEISHU_APP_ID=cli_xxxxxxxxxxxxxxxxxxxx
FEISHU_APP_SECRET=your_app_secret_here

# 传输模式：ws（默认，无需 Webhook）或 http（需要公网 URL）
FEISHU_TRANSPORT=ws

# 调试日志
DEBUG_FEISHU=
LOG_LEVEL=info
```

### 可选：代理配置

```bash
HTTP_PROXY=http://proxy.company.com:8080
HTTPS_PROXY=http://proxy.company.com:8080
NO_PROXY=localhost,127.0.0.1,*.company.com
```

### 可选：自定义设置

```bash
# Webhook 端口（默认 8080）
WEBHOOK_PORT=8080

# Cursor 执行超时时间（毫秒，默认 300000）
CURSOR_TIMEOUT=300000
```

---

## 规则和上下文

- `.claude/CLAUDE.md` - 项目指南（自动加载）
- `AGENTS.md` - 代理配置（自动加载）
- `.cursor/rules/` - 自定义规则目录

Cursor CLI 会自动加载这些文件作为上下文。

---

## 高级用法

### 构建自定义镜像

```bash
# 使用特定标签构建
docker build -t cursor-headless:v1.0 .

# 使用 buildkit 构建（缓存更快）
DOCKER_BUILDKIT=1 docker build -t cursor-headless:latest .
```

### 使用自定义 npm/PyPI 镜像源

如果使用内部包管理镜像：

```bash
# 1. 创建配置文件（这些会被 .gitignore 保护）
cp config/npmrc.example config/npmrc
cp config/pip.conf.example config/pip.conf

# 2. 编辑你的内部镜像源 URL
nano config/npmrc
nano config/pip.conf

# 3. 重新构建镜像
docker compose build
```

### 开发模式

```bash
# 挂载当前目录并以热重载方式运行
docker compose run --rm -v "$(pwd):/workspace" cursor-headless -p --force "开发任务"
```

---

## 安全

⚠️ **重要提示：**
- ✅ 不要将 `.env` 提交到 git（已在 `.gitignore` 中）
- ✅ 在 `.env` 或 CI/CD 密钥中存储 API Key
- ✅ 仅分析任务时使用只读挂载（`-v path:/workspace:ro`）
- ❌ 不要在代码或 Dockerfile 中硬编码凭证

**飞书相关：**
- 定期轮换 `FEISHU_APP_SECRET`
- 使用环境变量或 CI 密钥（不要硬编码）
- 定期检查容器日志中的未授权访问尝试

---

## 文档

| 文档 | 说明 |
|------|------|
| [飞书集成](./docs/feishu/FEISHU-INTEGRATION.md) | 完整的飞书设置指南 |
| [飞书 Node.js 指南](./docs/feishu/FEISHU_NODEJS_INTEGRATION.md) | Node.js 实现细节 |
| [迁移指南](./docs/migration/MIGRATION.md) | 从其他方案迁移 |

---

## 常见问题

### "image not found"
```bash
# 重新构建镜像
docker compose build
```

### "CURSOR_API_KEY is invalid"
```bash
# 验证 Key 格式
cat .env | grep CURSOR_API_KEY

# 检查 Cursor Dashboard 获取有效的 Key
# https://cursor.com/dashboard?tab=cloud-agents
```

### "Cannot connect to Feishu"
```bash
# 检查服务是否运行
docker compose logs feishu-bot

# 验证飞书设置中的 Webhook URL 与你的服务器一致

# 测试 Webhook 连接
curl -X POST http://localhost:8080/webhook/feishu \
  -H "Content-Type: application/json" \
  -d '{"type":"url_verification","challenge":"test"}'
```

### "Build fails: Unable to locate package"
```bash
# 不使用缓存重新构建
docker compose build --no-cache
```

---

## 贡献

欢迎贡献！请按以下步骤操作：

1. Fork 本仓库
2. 创建功能分支（`git checkout -b feature/amazing-feature`）
3. 提交更改（`git commit -m 'Add amazing feature'`）
4. 推送到分支（`git push origin feature/amazing-feature`）
5. 开启 Pull Request

详见 [CONTRIBUTING.md](./CONTRIBUTING.md)。

---

## 许可证

本项目采用 MIT 许可证 - 详见 [LICENSE](./LICENSE) 文件。

---

## 资源

- **Cursor**: https://cursor.com
- **Cursor CLI 文档**: https://cursor.com/docs/cli/headless
- **飞书开放平台**: https://open.feishu.cn/
- **Docker**: https://docker.com
- **Podman**: https://podman.io

---

## 支持

- **问题反馈**: [GitHub Issues](../../issues)
- **讨论交流**: [GitHub Discussions](../../discussions)
- **Cursor 支持**: https://cursor.com/support
