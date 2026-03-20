# 飞书集成指南

本文档说明如何在 cursor-agent 中集成飞书功能。

## 概述

飞书集成可以让 Cursor Headless Agent 与飞书平台进行交互，包括：

- 消息通知
- 工作流集成
- 文档同步
- 事件推送

**来源**：从 `agent` 项目（OpenCode）的飞书插件迁移

---

## 前置条件

1. **飞书账户**：有飞书开发者权限或应用管理权限
2. **应用注册**：已在飞书开放平台注册应用
3. **API Key**：获取 App ID 和 App Secret

---

## 快速开始

### 1. 获取飞书凭证

访问飞书开放平台获取应用凭证：
- **平台**：https://open.feishu.cn/app
- **获取**：App ID（应用 ID）和 App Secret（应用密钥）

### 2. 配置环境变量

```bash
# 复制模板
cp .env.example .env

# 编辑 .env，填入你的飞书凭证
cat >> .env << 'EOF'
FEISHU_APP_ID=cli_your_app_id_here
FEISHU_APP_SECRET=your_app_secret_here
EOF
```

**注意**：`.env` 文件包含敏感信息，**不要提交到 Git**。

### 3. 构建与运行

```bash
# 构建镜像（包括飞书支持）
docker build -t cursor-headless:feishu .

# 运行（带飞书环境变量）
./run-headless.sh "你的任务"

# 或常驻模式
./run-headless.sh --daemon
./run-headless.sh --exec "任务 1"
./run-headless.sh --exec "任务 2"
./run-headless.sh --stop-daemon
```

---

## 环境变量详解

### 必需变量

```bash
# Cursor Cloud Agent API Key
CURSOR_API_KEY=sk-proj-xxx
```

### 飞书相关变量

```bash
# 飞书应用 ID
# 来源：https://open.feishu.cn/app 的应用详情页
FEISHU_APP_ID=cli_xxxxxxxxxxxxxxxxxxxx

# 飞书应用密钥
# 注意：这是敏感信息，不要泄露或提交到版本库！
FEISHU_APP_SECRET=your_app_secret_here

# 飞书调试日志级别（可选）
# 值：info / debug / warn / error
DEBUG_FEISHU=
```

### 可选变量

```bash
# 企业代理（如需要）
HTTP_PROXY=http://proxy.company.com:8080
HTTPS_PROXY=http://proxy.company.com:8080
NO_PROXY=localhost,127.0.0.1,*.company.com

# 日志级别
LOG_LEVEL=info
```

---

## 配置文件说明

### config/plugins/feishu.json

飞书插件配置文件。使用环境变量占位符：

```json
{
    "appId": "${FEISHU_APP_ID}",
    "appSecret": "${FEISHU_APP_SECRET}",
    "logLevel": "info",
    "directory": "/workspace/.logs"
}
```

**占位符替换**：
- `${FEISHU_APP_ID}` → 从 `FEISHU_APP_ID` 环境变量读取
- `${FEISHU_APP_SECRET}` → 从 `FEISHU_APP_SECRET` 环境变量读取
- `logLevel` → 日志级别
- `directory` → 日志存储目录

---

## 使用示例

### 示例 1：只读分析（默认）

```bash
./run-headless.sh "分析这个项目的飞书集成"
```

**结果**：Cursor 分析代码并输出报告，不修改文件。

### 示例 2：允许修改

```bash
CURSOR_FORCE=1 ./run-headless.sh "为飞书集成添加错误处理"
```

**结果**：Cursor 可以修改代码文件。

### 示例 3：常驻容器（适合多个任务）

```bash
# 启动常驻容器
./run-headless.sh --daemon

# 任务 1
./run-headless.sh --exec "查看 config/plugins/feishu.json"

# 任务 2
./run-headless.sh --exec "Add unit tests for feishu"

# 任务 3
CURSOR_FORCE=1 ./run-headless.sh --exec "Optimize feishu API calls"

# 完成后停止容器
./run-headless.sh --stop-daemon
```

---

## 常见问题

### Q1：如何验证飞书凭证是否正确？

```bash
# 构建镜像后进入容器
docker run -it cursor-headless:feishu /bin/bash

# 检查环境变量
echo $FEISHU_APP_ID
echo $FEISHU_APP_SECRET

# 检查配置文件
cat /root/.config/cursor/plugins/feishu.json
```

### Q2：飞书 App Secret 如何安全管理？

**不要**：
- ❌ 写入 Dockerfile
- ❌ 提交到 Git
- ❌ 在日志中输出

**应该**：
- ✅ 存储在 `.env` 文件（gitignored）
- ✅ 使用 CI/CD secrets（GitLab/GitHub）
- ✅ 定期轮换密钥

### Q3：如何在 CI/CD 中使用飞书集成？

**GitLab CI 示例**：

```yaml
analyze-with-cursor:
  image: cursor-headless:latest
  script:
    - ./run-headless.sh "Analyze code with Feishu"
  env:
    CURSOR_API_KEY: $CURSOR_API_KEY
    FEISHU_APP_ID: $FEISHU_APP_ID
    FEISHU_APP_SECRET: $FEISHU_APP_SECRET
```

**GitHub Actions 示例**：

```yaml
- name: Cursor analysis with Feishu
  env:
    CURSOR_API_KEY: ${{ secrets.CURSOR_API_KEY }}
    FEISHU_APP_ID: ${{ secrets.FEISHU_APP_ID }}
    FEISHU_APP_SECRET: ${{ secrets.FEISHU_APP_SECRET }}
  run: ./run-headless.sh "Analyze code"
```

### Q4：如何调试飞书集成问题？

```bash
# 启用调试日志
LOG_LEVEL=debug DEBUG_FEISHU=1 ./run-headless.sh "test"

# 或在 .env 中设置
echo "DEBUG_FEISHU=1" >> .env
echo "LOG_LEVEL=debug" >> .env

./run-headless.sh "test"
```

### Q5：飞书集成支持哪些功能？

当前支持：
- ✅ 消息通知
- ✅ 机器人集成
- ✅ OpenCode 插件兼容

计划支持：
- 🔄 工作流触发
- 🔄 文档同步
- 🔄 事件推送

---

## 关键文件

| 文件 | 用途 | 位置 |
|------|------|------|
| Dockerfile | 构建镜像（包含飞书依赖） | `/Dockerfile` |
| .env | 环境变量（包含飞书凭证） | `/.env` |
| .env.example | 环境变量模板 | `/.env.example` |
| docker-compose.yml | 容器编排 | `/docker-compose.yml` |
| config/plugins/feishu.json | 飞书插件配置 | `/config/plugins/feishu.json` |
| run-headless.sh | 启动脚本 | `/run-headless.sh` |

---

## 技术细节

### 镜像构建

Dockerfile 中的飞书相关步骤：

```dockerfile
# Node.js 20（支持 npm 包）
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && \
    apt-get install -y nodejs

# 飞书配置文件
COPY config/plugins/ /root/.config/cursor/plugins/
```

### 环境变量传递

`run-headless.sh` 在启动容器时自动传递飞书相关的 ENV：

```bash
ENV_ARGS=(-e CURSOR_API_KEY="$CURSOR_API_KEY")
[[ -n "$FEISHU_APP_ID" ]] && ENV_ARGS+=(-e FEISHU_APP_ID="$FEISHU_APP_ID")
[[ -n "$FEISHU_APP_SECRET" ]] && ENV_ARGS+=(-e FEISHU_APP_SECRET="$FEISHU_APP_SECRET")

docker run --rm "${ENV_ARGS[@]}" ...
```

### 配置文件占位符替换

在 Dockerfile 中，飞书配置文件的占位符会在容器运行时动态替换：

```dockerfile
RUN mkdir -p /root/.config/cursor/plugins && \
    envsubst < config/plugins/feishu.json.template > /root/.config/cursor/plugins/feishu.json
```

---

## 与 OpenCode 的对比

| 方面 | cursor-agent | agent (OpenCode) |
|------|-------------|-----------------|
| 部署方式 | 容器 CLI + docker-compose | 长期服务 + Kubernetes |
| 飞书集成 | npm 包 + 配置文件 | opencode-feishu@0.3.7 插件 |
| 存储 | 临时（/workspace/.logs） | 持久（/opt/opencode） |
| 会话管理 | 无（一次性任务） | 有（在线代理） |
| 配置方式 | 环境变量 + 文件 | 环境变量 + 启动脚本 |

---

## 故障排查

### 问题 1：飞书凭证无效

```
错误: FEISHU_APP_ID 或 FEISHU_APP_SECRET 无效
```

**解决**：
1. 验证 .env 文件内容：`cat .env`
2. 确认飞书平台上的应用 ID 和密钥
3. 检查是否误复制了空格或引号

### 问题 2：飞书 API 调用失败

```
错误: Cannot connect to Feishu API
```

**解决**：
1. 检查网络连接
2. 验证代理配置（如有代理）
3. 检查飞书平台的应用权限配置
4. 启用调试日志：`LOG_LEVEL=debug ./run-headless.sh "test"`

### 问题 3：日志目录权限错误

```
错误: Permission denied: /workspace/.logs
```

**解决**：
```bash
# 确保日志目录可写
chmod 777 /workspace/.logs
# 或重新创建
rm -rf /workspace/.logs && mkdir -p /workspace/.logs
```

---

## 最佳实践

✅ **推荐做法**：

1. **使用 .env 管理凭证**
   ```bash
   cp .env.example .env
   # 编辑 .env 填入真实凭证
   ```

2. **定期轮换 App Secret**
   - 每 90 天更换一次
   - 更新 .env 和 CI/CD secrets

3. **启用调试日志**（排查问题时）
   ```bash
   LOG_LEVEL=debug DEBUG_FEISHU=1 ./run-headless.sh "test"
   ```

4. **常驻模式（批量任务）**
   ```bash
   ./run-headless.sh --daemon
   # ... 多个 --exec 任务
   ./run-headless.sh --stop-daemon
   ```

❌ **避免做法**：

1. **不要提交 .env 到 Git**
   ```bash
   # .gitignore 应包含
   .env
   .env.local
   .logs/
   ```

2. **不要在日志中输出 App Secret**
   ```bash
   # ❌ 不好
   echo "Secret: $FEISHU_APP_SECRET"

   # ✅ 好
   echo "Secret configured"
   ```

3. **不要在 Dockerfile 中硬编码凭证**
   ```dockerfile
   # ❌ 不要这样做
   ENV FEISHU_APP_SECRET=xxx

   # ✅ 用占位符
   COPY config/plugins/feishu.json /root/.config/cursor/plugins/
   ```

---

## 相关资源

- **飞书开发平台**：https://open.feishu.cn/
- **飞书 API 文档**：https://open.feishu.cn/document
- **OpenCode 项目**：`../agent/`
- **Cursor 文档**：https://cursor.com/docs/cli/headless

---

## 版本历史

| 版本 | 日期 | 变更 |
|------|------|------|
| v1.0 | 2026-03-18 | 初始创建，包含飞书集成指南 |

---

**最后更新**：2026-03-18
**用途**：cursor-agent 飞书集成文档
**状态**：活跃
