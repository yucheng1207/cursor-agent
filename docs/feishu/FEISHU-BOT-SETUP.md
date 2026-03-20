# 飞书机器人配置指南

## 概述

这个飞书机器人是 cursor-agent 的通信接口，可以：
- 在飞书中接收命令
- 调用 cursor-agent 容器执行任务
- 将结果返回飞书

**架构**：
```
飞书机器人发送消息
    ↓
feishu-bot.py 监听 webhook
    ↓
调用 podman run cursor-headless:feishu
    ↓
将结果发回飞书
```

---

## 前置条件

1. **cursor-headless:feishu 镜像已构建**
   ```bash
   podman build -t cursor-headless:feishu .
   ```

2. **Python 3.7+ 已安装**
   ```bash
   python3 --version
   ```

3. **podman 或 docker 可用**
   ```bash
   podman --version  # 或 docker --version
   ```

4. **飞书应用凭证**
   - 已有 `FEISHU_APP_ID` 和 `FEISHU_APP_SECRET`
   - 存储在 `.env` 文件中

---

## 快速开始（3 步）

### Step 1：安装依赖

```bash
pip install -r requirements-bot.txt

# 或使用虚拟环境
python3 -m venv venv
source venv/bin/activate  # macOS/Linux
pip install -r requirements-bot.txt
```

### Step 2：配置飞书应用

**在飞书开放平台**：
1. 访问 https://open.feishu.cn/app
2. 进入你的应用详情
3. 找到"机器人"或"应用"配置
4. 设置回调地址 **Webhook URL**（见下文）

### Step 3：启动机器人

```bash
# 使用启动脚本
bash start-feishu-bot.sh

# 或直接运行
python3 feishu-bot.py
```

默认监听 `http://0.0.0.0:5000`

---

## Webhook 配置

### 回调地址设置

在飞书应用后台，设置以下回调地址：

```
http://<你的服务器IP或域名>:5000/webhook/feishu
```

**例子**：
- 本地测试：`http://127.0.0.1:5000/webhook/feishu`
- 云服务器：`http://your-server.com:5000/webhook/feishu`
- 使用内网穿透：`http://your-ngrok-url.ngrok.io/webhook/feishu`

### 订阅事件

在飞书应用的事件设置中，订阅以下事件：
- ✅ `im.message.receive_v1` （接收消息）

---

## 环境变量

### 必需变量

```bash
# .env 文件中配置

# Cursor Cloud Agent API Key - Get from https://cursor.com/dashboard?tab=cloud-agents
CURSOR_API_KEY=your_cursor_api_key_here

# 飞书应用凭证 - Get from https://open.feishu.cn/app
FEISHU_APP_ID=cli_xxxxxxxxxxxxxxxxxxxx
FEISHU_APP_SECRET=your_app_secret_here
```

### 可选变量

```bash
# 机器人服务端口（默认 5000）
BOT_PORT=5000

# 容器镜像（默认 localhost/cursor-headless:feishu）
CONTAINER_IMAGE=localhost/cursor-headless:feishu

# 使用 podman（默认 true）或 docker（设置为 false）
USE_PODMAN=true
```

---

## 使用示例

### 示例 1：代码分析（只读）

在飞书中发送：
```
分析 src/main.py 文件，看看有什么改进建议
```

**机器人会**：
1. 接收消息
2. 调用 cursor-agent 分析
3. 返回分析结果

### 示例 2：代码修改

```
给 src/utils.py 中的所有函数添加文档字符串
```

**机器人会**：
1. 执行 cursor-agent
2. 修改文件
3. 返回修改结果

### 示例 3：特定任务

```
使用 prettier 格式化所有 .js 文件
```

---

## API 端点

### 健康检查

```bash
curl http://localhost:5000/health
```

**响应**：
```json
{
  "status": "ok",
  "bot_name": "cursor-agent-feishu-bot",
  "timestamp": "2026-03-19T12:34:56.789012"
}
```

### 查看所有任务结果

```bash
curl http://localhost:5000/api/tasks
```

### 查看特定用户的任务结果

```bash
curl http://localhost:5000/api/tasks/<user_id>
```

---

## 故障排查

### 问题 1：容器镜像不存在

```
错误: image not found
```

**解决**：
```bash
podman build -t cursor-headless:feishu .
```

### 问题 2：飞书凭证无效

```
✗ 飞书令牌获取失败: xxx
```

**解决**：
1. 检查 `.env` 中的 `FEISHU_APP_ID` 和 `FEISHU_APP_SECRET`
2. 确认应用已启用
3. 确认在飞书开放平台中获取了正确的凭证

### 问题 3：Webhook 无法连接

```
ConnectionRefusedError
```

**解决**：
1. 确保机器人服务正在运行：`curl http://localhost:5000/health`
2. 确认防火墙允许 5000 端口
3. 如果是公网，使用内网穿透（ngrok）：
   ```bash
   ngrok http 5000
   # 将 ngrok 提供的 URL 配置到飞书
   ```

### 问题 4：任务执行超时

```
✗ 任务超时（超过 5 分钟）
```

**解决**：
- 任务默认超时为 5 分钟
- 可以修改 `feishu-bot.py` 中的 `timeout=300` 参数

### 问题 5：Python 依赖缺失

```
ModuleNotFoundError: No module named 'flask'
```

**解决**：
```bash
pip install -r requirements-bot.txt
```

---

## 日志输出

机器人会打印详细的日志：

```
[2026-03-19 12:34:56] 收到飞书消息
   Sender ID: ou_xxxxx
   Message Type: text
   文本内容: 分析这个项目...

[2026-03-19 12:34:57] 开始执行任务: ou_xxxxx
   Prompt: 分析这个项目...
   执行命令: podman run --rm ...

✓ 任务成功完成 (ou_xxxxx)
   输出长度: 1234 字符

✓ 消息已发送到 ou_xxxxx
```

---

## 长期运行

### 使用 systemd（推荐 Linux）

创建 `/etc/systemd/system/feishu-bot.service`：

```ini
[Unit]
Description=Feishu Bot for cursor-agent
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/path/to/cursor-agent
ExecStart=/path/to/cursor-agent/start-feishu-bot.sh
Restart=always
RestartSec=10
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
```

然后启动：
```bash
sudo systemctl daemon-reload
sudo systemctl start feishu-bot
sudo systemctl enable feishu-bot

# 查看日志
sudo journalctl -u feishu-bot -f
```

### 使用 Docker Compose

添加到 `docker-compose.yml`：

```yaml
feishu-bot:
  image: python:3.11-slim
  working_dir: /app
  volumes:
    - .:/app
    - /var/run/podman/podman.sock:/var/run/podman/podman.sock  # 或 /var/run/docker.sock
  environment:
    - CURSOR_API_KEY=${CURSOR_API_KEY}
    - FEISHU_APP_ID=${FEISHU_APP_ID}
    - FEISHU_APP_SECRET=${FEISHU_APP_SECRET}
    - BOT_PORT=5000
    - USE_PODMAN=true
  ports:
    - "5000:5000"
  command: >
    bash -c "
      pip install -q -r requirements-bot.txt &&
      python3 feishu-bot.py
    "
  restart: always
```

启动：
```bash
docker-compose up -d feishu-bot
```

### 使用 tmux（临时测试）

```bash
tmux new-session -d -s feishu-bot
tmux send-keys -t feishu-bot "cd /path/to/cursor-agent && bash start-feishu-bot.sh" Enter

# 查看日志
tmux attach-session -t feishu-bot

# 关闭
tmux kill-session -t feishu-bot
```

---

## 安全考虑

### ✅ 已实施的安全措施

1. **凭证管理**
   - App Secret 存储在 `.env`（gitignored）
   - 不在代码中硬编码
   - 不在日志中输出完整密钥

2. **消息验证**
   - 实现飞书签名验证（可选增强）
   - 限制命令执行范围

3. **容器隔离**
   - 使用 `:ro`（只读）挂载进行分析
   - 允许修改时使用读写挂载

### ⚠️ 建议

- 定期轮换 FEISHU_APP_SECRET（90 天）
- 使用 CI/CD 加密管理生产环境凭证
- 启用飞书的应用权限控制
- 限制机器人能执行的命令范围

---

## 高级配置

### 添加命令前缀

修改 `feishu-bot.py`，在处理消息前检查前缀：

```python
# 示例：只处理以 /cursor 开头的消息
if text.startswith("/cursor"):
    text = text.replace("/cursor", "").strip()
    run_cursor_task(text, sender_id)
```

### 限制任务长度

修改执行函数中的超时和输出限制：

```python
timeout=600  # 改为 10 分钟
if len(output) > 5000:  # 改为 5000 字符限制
    output = output[:5000] + f"\n... (已截断)"
```

### 添加任务队列

使用 Redis 或 Celery 处理多个并发任务。

---

## 版本历史

| 版本 | 日期 | 说明 |
|------|------|------|
| v1.0 | 2026-03-19 | 初始版本：基本的 webhook + cursor-agent 集成 |

---

## 相关文档

- **cursor-agent README**: `README.md`
- **Feishu 集成指南**: `docs/feishu/FEISHU-INTEGRATION.md`
- **飞书开放平台**: https://open.feishu.cn/
- **飞书 API 文档**: https://open.feishu.cn/document

---

**最后更新**: 2026-03-19
**作者**: Claude Code
**状态**: 活跃
