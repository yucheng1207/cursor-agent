/**
 * Cursor Agent with Feishu Integration
 * 使用 cursor-feishu npm 包通过飞书与 Cursor Headless CLI 交互
 */

import { createFeishuService } from 'cursor-feishu'
import { exec } from 'child_process'
import { promisify } from 'util'
import { config as dotenvConfig } from 'dotenv'

// 加载 .env 文件
dotenvConfig()

const execAsync = promisify(exec)

// 从环境变量读取配置
const config = {
  appId: process.env.FEISHU_APP_ID,
  appSecret: process.env.FEISHU_APP_SECRET,
  cursorApiKey: process.env.CURSOR_API_KEY,
  timeout: parseInt(process.env.CURSOR_TIMEOUT || '300000', 10), // 默认 5 分钟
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
async function handleMessage(msg) {
  console.log(`📨 收到消息:`)
  console.log(`   来源: ${msg.chatId}`)
  console.log(`   内容: ${msg.content}`)
  console.log(`   应该回复: ${msg.shouldReply}`)

  // 只在群聊中被 @提及时才回复，或单聊中总是回复
  if (!msg.shouldReply) {
    console.log('👂 群聊但未被 @提及，跳过回复')
    return
  }

  const sender = await global.service.getSender()

  try {
    // 发送处理中的提示
    await sender.sendText(msg.chatId, '⏳ 正在处理中...')

    // 调用 Cursor 处理用户的请求
    const result = await callCursor(msg.content)

    // 截断长输出
    const response = truncateMessage(result)

    // 发送结果
    await sender.sendText(msg.chatId, response)
    console.log(`✅ 已回复到 ${msg.chatId}`)
  } catch (error) {
    console.error('❌ 处理消息失败:', error.message)

    // 发送错误消息到飞书
    const errorMsg = `❌ 错误: ${error.message}`
    try {
      await sender.sendText(msg.chatId, errorMsg)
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
    // 创建飞书服务
    const service = await createFeishuService({
      appId: config.appId,
      appSecret: config.appSecret,
      onMessage: handleMessage,
      onBotAdded: handleBotAdded,
    })

    // 存储到全局作用域供 handleMessage 使用
    global.service = service

    // 启动长连接
    console.log('🔗 连接飞书 WebSocket...')
    await service.run()

    console.log('✅ Feishu 服务已启动')
  } catch (error) {
    console.error('❌ 启动失败:', error.message)
    process.exit(1)
  }
}

// 优雅关闭
process.on('SIGINT', () => {
  console.log('\n📍 收到关闭信号，正在优雅退出...')
  process.exit(0)
})

process.on('SIGTERM', () => {
  console.log('\n📍 收到终止信号，正在优雅退出...')
  process.exit(0)
})

// 启动应用
start()
