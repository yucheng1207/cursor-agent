# Cursor Agent + feishu-agent-bridge Node.js 集成指南

这是使用 feishu-agent-bridge npm 包的 Node.js 实现，相比 Python 版本提供更好的类型安全和现代化的架构。

## 功能特性

✅ 飞书 WebSocket 长连接
✅ 消息接收与发送
✅ 群聊智能判断（仅 @提及时回复）
✅ 完整 TypeScript 类型支持
✅ 流式消息更新

## 快速开始

### 1. 配置环境变量

```bash
# 复制 .env 模板
cp .env.example .env

# 编辑 .env，填入：
FEISHU_APP_ID=your_app_id
FEISHU_APP_SECRET=your_app_secret
CURSOR_API_KEY=your_cursor_key
```

### 2. 本地运行

```bash
# 安装依赖
npm install

# 启动应用
npm start

# 或开发模式（自动重启）
npm run dev
```

### 3. Docker 运行

```bash
# 构建镜像
docker-compose build

# 启动 feishu-bot 服务
docker-compose up -d feishu-bot

# 查看日志
docker-compose logs -f feishu-bot

# 停止服务
docker-compose stop feishu-bot
```

## 项目结构

```
cursor-agent/
├── app.js                    # 主应用文件
├── package.json              # npm 配置
├── Dockerfile                # Docker 镜像
├── docker-compose.yml        # 服务编排
├── .env.example              # 环境变量模板
└── docs/feishu/
    └── FEISHU_NODEJS_INTEGRATION.md  # 本文档（feishu-agent-bridge Node.js 集成）
```

## 消息处理流程

```
飞书消息
  ↓
WebSocket 连接 (feishu-agent-bridge)
  ↓
onMessage 回调
  ↓
检查是否需要回复 (shouldReply)
  ↓
[可选] 调用 Cursor API 处理
  ↓
发送回复到飞书
```

## 与 feishu-bot.py 的区别

| 特性 | Node.js 版本 | Python 版本 |
|------|------------|-----------|
| 类型安全 | ✅ TypeScript | ❌ 动态类型 |
| npm 包管理 | ✅ 独立包 | ❌ 内置代码 |
| 性能 | ⚡ 更快 | 🐢 较慢 |
| 维护性 | ✅ 更好 | ⚠️ 复杂 |
| 现代化 | ✅ ES Module | ⚠️ 传统脚本 |

## 环境变量

### 必需
- `FEISHU_APP_ID` - 飞书应用 ID
- `FEISHU_APP_SECRET` - 飞书应用密钥

### 传输模式（feishu-agent-bridge ≥ 1.2.0）
- `FEISHU_TRANSPORT` — `http`（默认，Webhook + 公网/ngrok）| `ws`（长连接，飞书选「使用长连接接收事件」）| `both`（双开，勿重复订阅同一事件）

### 可选
- `CURSOR_API_KEY` - Cursor API 密钥（用于集成 Cursor 功能）
- `LOG_LEVEL` - 日志级别（info/debug/warn/error）
- `NODE_ENV` - Node.js 环境（production/development）

## 扩展功能

### 集成 Cursor API

编辑 `app.js` 中的 `handleMessage` 函数，调用 Cursor Headless CLI：

```javascript
async function handleMessage(msg) {
  if (!msg.shouldReply) return

  try {
    // 调用 Cursor 处理消息
    const result = await callCursorAPI(msg.content)
    
    // 发送结果回飞书
    const sender = await service.getSender()
    await sender.sendText(msg.chatId, result)
  } catch (error) {
    console.error('处理失败:', error.message)
  }
}
```

### 自定义消息处理

```javascript
// app.js 中修改处理逻辑
async function handleMessage(msg) {
  // 添加自定义业务逻辑
  if (msg.content.includes('关键词')) {
    // 执行特定操作
  }
}
```

## 故障排查

### 问题 1：无法连接到飞书

```
错误：连接飞书 WebSocket 失败
原因：FEISHU_APP_ID 或 FEISHU_APP_SECRET 无效
解决：检查 .env 配置是否正确
```

### 问题 2：Docker 构建失败

```
npm install / npm ci 失败
原因：`feishu-agent-bridge` 尚未发布到 npm，或 package-lock 与 registry 上 tarball 的 integrity 不一致
解决：在 feishu-agent-bridge 仓库执行 `npm publish` 后，于 cursor-agent 目录执行 `npm install` 更新 lock；检查网络/内部镜像源；可加 `--no-cache` 重试构建
```

### 问题 3：消息未收到

```
原因：未启用飞书事件订阅
解决：检查飞书应用是否启用消息接收事件
```

## 性能优化

- WebSocket 长连接（无需轮询）
- 事件驱动（高效处理）
- 类型检查（编译时发现错误）
- Docker 容器化（隔离运行）

## 相关文档

- [feishu-agent-bridge npm 包](https://www.npmjs.com/package/feishu-agent-bridge)
- [飞书开发文档](https://open.feishu.cn)
- [Cursor Headless CLI](https://cursor.com/docs/cli/headless)

## 贡献

有问题或建议？欢迎提交 Issue 或 PR！

---

**最后更新**: 2026-03-20
**版本**: 1.1.0
