/**
 * Cursor Agent with Feishu Integration
 * 使用 feishu-agent-bridge（通用飞书桥接）连接飞书与 Cursor Headless CLI
 *
 * 架构（由 FEISHU_TRANSPORT 控制）:
 * - http: 飞书 HTTP Webhook → Express → Cursor → 回复
 * - ws: 飞书长连接（WSClient）→ Cursor → 回复（无需公网 Webhook URL）
 * - both: 同时启用 WS + HTTP（飞书勿对同一事件重复订阅）
 */

import { createFeishuService } from 'feishu-agent-bridge'
import { exec } from 'child_process'
import { promisify } from 'util'
import { config as dotenvConfig } from 'dotenv'
import express from 'express'

// 加载 .env 文件
dotenvConfig()

const execAsync = promisify(exec)

/** @returns {'http'|'ws'|'both'} */
function feishuTransport() {
  const v = (process.env.FEISHU_TRANSPORT || 'http').toLowerCase().trim()
  if (v === 'ws' || v === 'websocket' || v === 'long') return 'ws'
  if (v === 'both' || v === 'dual') return 'both'
  return 'http'
}

// 从环境变量读取配置
const config = {
  appId: process.env.FEISHU_APP_ID,
  appSecret: process.env.FEISHU_APP_SECRET,
  cursorApiKey: process.env.CURSOR_API_KEY,
  timeout: parseInt(process.env.CURSOR_TIMEOUT || '300000', 10), // 默认 5 分钟
  webhookPort: parseInt(process.env.WEBHOOK_PORT || '8080', 10),
  webhookPath: process.env.WEBHOOK_PATH || '/webhook/feishu',
  verificationToken: process.env.FEISHU_VERIFICATION_TOKEN || 'cursor-agent-webhook',
  transport: feishuTransport(),
}

// 验证必需的配置
if (!config.appId || !config.appSecret) {
  console.error('❌ 错误：缺少 FEISHU_APP_ID 或 FEISHU_APP_SECRET 环境变量')
  process.exit(1)
}

if (!config.cursorApiKey) {
  console.error('❌ 错误：缺少 CURSOR_API_KEY 环境变量')
  process.exit(1)
}

console.log('🚀 启动 Cursor Agent with Feishu 集成...')

/**
 * 调用 Cursor Headless CLI 处理消息
 */
async function callCursor(prompt) {
  console.log(`⚙️  调用 Cursor: ${prompt.substring(0, 100)}...`)

  try {
    const env = {
      ...process.env,
      CURSOR_API_KEY: config.cursorApiKey,
    }

    const { stdout, stderr } = await execAsync(
      `agent --trust "${prompt.replace(/"/g, '\\"')}"`,
      {
        env,
        timeout: config.timeout,
        maxBuffer: 10 * 1024 * 1024, // 10MB 缓冲区
      }
    )

    if (stderr) {
      console.warn('⚠️  Cursor 警告:', stderr.substring(0, 200))
    }

    return stdout.trim()
  } catch (error) {
    if (error.killed) {
      throw new Error(`Cursor 执行超时（${config.timeout / 1000}秒）`)
    }
    throw new Error(`Cursor 执行失败: ${error.message}`)
  }
}

/**
 * 截断长消息
 */
function truncateMessage(text, maxLength = 2000) {
  if (text.length <= maxLength) return text
  return text.substring(0, maxLength) + `\n\n... (已截断，共 ${text.length} 字符)`
}

/**
 * 消息处理器
 */
async function handleMessage(msgCtx) {
  console.log(`📨 收到消息:`)
  console.log(`   来源: ${msgCtx.chatId}`)
  console.log(`   内容: ${msgCtx.content}`)
  console.log(`   应该回复: ${msgCtx.shouldReply}`)

  // 只在群聊中被 @提及时才回复，或单聊中总是回复
  if (!msgCtx.shouldReply) {
    console.log('👂 群聊但未被 @提及，跳过回复')
    return
  }

  const sender = await global.service.getSender()

  try {
    // 发送处理中的提示
    await sender.sendText(msgCtx.chatId, '⏳ 正在处理中...')

    // 调用 Cursor 处理用户的请求
    const result = await callCursor(msgCtx.content)

    // 截断长输出
    const response = truncateMessage(result)

    // 发送结果
    await sender.sendText(msgCtx.chatId, response)
    console.log(`✅ 已回复到 ${msgCtx.chatId}`)
  } catch (error) {
    console.error('❌ 处理消息失败:', error.message)

    // 发送错误消息到飞书
    const errorMsg = `❌ 错误: ${error.message}`
    try {
      await sender.sendText(msgCtx.chatId, errorMsg)
    } catch (sendError) {
      console.error('❌ 发送错误消息失败:', sendError.message)
    }
  }
}

/**
 * Bot 入群事件处理
 */
async function handleBotAdded(chatId) {
  console.log(`✨ Bot 已加入群聊: ${chatId}`)
  try {
    const sender = await global.service.getSender()
    await sender.sendText(chatId, '👋 Hi，我是 Cursor Agent Bot！有任何问题可以 @我')
  } catch (error) {
    console.error('❌ 发送欢迎消息失败:', error.message)
  }
}

/**
 * 启动服务
 */
async function start() {
  try {
    // 创建飞书服务（ws / both 时会在内部启动 Lark WSClient）
    const service = await createFeishuService({
      appId: config.appId,
      appSecret: config.appSecret,
      transport: config.transport,
      onMessage: handleMessage,
      onBotAdded: handleBotAdded,
    })

    // 存储到全局作用域供回调使用
    global.service = service

    console.log(`📡 飞书传输模式: ${service.transport}`)

    // ========== HTTP 服务 ==========
    const app = express()
    app.use(express.json())

    // 健康检查（任意模式均提供）
    app.get('/health', (req, res) => {
      res.json({
        status: 'ok',
        feishuTransport: service.transport,
        timestamp: new Date().toISOString(),
      })
    })

    // 仅 http / both：飞书 Webhook
    if (config.transport === 'ws') {
      console.log('💡 纯 WS 模式：飞书请选择「使用长连接接收事件」，无需配置请求地址')
    }

    if (config.transport === 'http' || config.transport === 'both') {
    // 飞书 URL 校验有时会发 GET（带 query challenge），统一返回 JSON
    app.get(config.webhookPath, (req, res) => {
      const challenge = req.query.challenge
      if (challenge) {
        console.log('✓ 飞书 URL 验证 (GET)')
        return res.type('application/json').json({ challenge })
      }
      return res.type('application/json').status(400).json({ code: -1, msg: 'missing challenge' })
    })

    // 飞书 Webhook 回调
    app.post(config.webhookPath, async (req, res) => {
      // 确保始终返回 JSON，避免飞书报「不是合法的JSON格式」
      const sendJson = (obj) => res.type('application/json').json(obj)
      try {
        console.log(`\n[${new Date().toISOString()}] 收到飞书 Webhook 回调`)

        const payload = req.body || {}

        // 飞书 URL 验证（旧版：type + challenge）
        if (payload.type === 'url_verification' && payload.challenge) {
          console.log('✓ 飞书 URL 验证 (POST, v1)')
          return sendJson({ challenge: payload.challenge })
        }

        // Schema 2.0：URL 校验（event_type 为 url_verification，challenge 在 event 内）
        const eventTypeV2 = payload.header?.event_type
        if (payload.schema === '2.0' && eventTypeV2 === 'url_verification') {
          const ch = payload.event?.challenge ?? payload.challenge
          if (ch) {
            console.log('✓ 飞书 URL 验证 (POST, schema 2.0)')
            return sendJson({ challenge: ch })
          }
        }

        // 事件回调：兼容旧版 event_callback 与 Schema 2.0（无 type 字段）
        const isLegacyCallback = payload.type === 'event_callback'
        const isSchemaV2Event =
          payload.schema === '2.0' &&
          eventTypeV2 &&
          eventTypeV2 !== 'url_verification'

        if (isLegacyCallback || isSchemaV2Event) {
          const message = payload.event?.message
          // 单聊/群聊：chat_id 常在 message 上（2.0）；旧版有时在 event.chat_id
          const chatId = message?.chat_id || payload.event?.chat_id
          const chatType =
            message?.chat_type ||
            payload.event?.chat_type ||
            'group'

          if (message && message.message_type === 'text' && chatId) {
            try {
              const content = JSON.parse(message.content || '{}')
              const text = content.text || ''

              if (text) {
                const sender = payload.event?.sender
                const msgCtx = {
                  chatId,
                  messageId: message.message_id,
                  messageType: message.message_type,
                  content: text,
                  rawContent: message.content,
                  chatType,
                  senderId:
                    sender?.sender_id?.user_id ||
                    sender?.sender_id?.open_id ||
                    '',
                  rootId: message.root_id,
                  createTime: message.create_time,
                  shouldReply: true,
                }

                console.log(
                  `📬 Webhook 文本消息 chat=${chatId} chatType=${chatType} len=${text.length}`
                )
                handleMessage(msgCtx).catch(err => {
                  console.error('❌ 处理 Webhook 消息失败:', err.message)
                })
              }
            } catch (err) {
              console.error('❌ 解析 Webhook 消息失败:', err.message)
            }
          } else if (message && chatId) {
            console.log(
              `👂 收到非文本消息或缺 chat_id: type=${message.message_type} chatId=${chatId || 'none'}`
            )
          }

          // 飞书要求尽快返回；旧版 code=0，2.0 也兼容
          return sendJson({ code: 0 })
        }

        console.warn(
          '⚠ 未知的请求类型',
          JSON.stringify({
            type: payload.type,
            schema: payload.schema,
            event_type: eventTypeV2,
            keys: Object.keys(payload),
          })
        )
        return sendJson({ code: -1, msg: 'unknown type' })
      } catch (error) {
        console.error('❌ Webhook 处理异常:', error.message)
        return res.type('application/json').status(500).json({ code: -1, msg: error.message })
      }
    })
    }

    // 启动 HTTP 服务器
    const server = app.listen(config.webhookPort, () => {
      console.log(`✅ HTTP 服务已启动（端口 ${config.webhookPort}）`)
      if (config.transport === 'http' || config.transport === 'both') {
        console.log(`   Webhook: http://localhost:${config.webhookPort}${config.webhookPath}`)
        console.log(`\n📋 飞书「发送到开发者服务器」时配置上述 URL（公网/ngrok）`)
      }
      if (config.transport === 'ws') {
        console.log(`   仅健康检查: http://localhost:${config.webhookPort}/health`)
      }
    })

    // 优雅关闭
    const shutdown = async () => {
      console.log('\n📍 收到关闭信号，正在优雅退出...')
      server.close(async () => {
        await service.shutdown()
        process.exit(0)
      })
    }

    process.on('SIGINT', shutdown)
    process.on('SIGTERM', shutdown)

    console.log('✅ Cursor Agent 服务已启动')
  } catch (error) {
    console.error('❌ 启动失败:', error.message)
    process.exit(1)
  }
}

// 启动应用
start()
