/**
 * Cursor Agent with Feishu Integration
 * 使用 cursor-feishu npm 包通过飞书与 Cursor Headless CLI 交互
 */

import { createFeishuService } from 'cursor-feishu'

// 从环境变量读取配置
const config = {
  appId: process.env.FEISHU_APP_ID,
  appSecret: process.env.FEISHU_APP_SECRET,
  cursorApiKey: process.env.CURSOR_API_KEY,
}

// 验证必需的配置
if (!config.appId || !config.appSecret) {
  console.error('❌ 错误：缺少 FEISHU_APP_ID 或 FEISHU_APP_SECRET 环境变量')
  process.exit(1)
}

if (!config.cursorApiKey) {
  console.error('⚠️  警告：缺少 CURSOR_API_KEY 环境变量，某些功能可能不可用')
}

console.log('🚀 启动 Cursor Agent with Feishu 集成...')

/**
 * 消息处理器
 * 这里可以集成 Cursor API 来处理飞书消息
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

  try {
    // TODO: 这里集成 Cursor Headless CLI 来处理用户的请求
    // 示例:
    const response = `我收到了你的消息: "${msg.content}"\n\n稍后会通过 Cursor 处理并回复。`

    // 发送回复
    const sender = await service.getSender()
    await sender.sendText(msg.chatId, response)
    console.log(`✅ 已回复到 ${msg.chatId}`)
  } catch (error) {
    console.error('❌ 处理消息失败:', error.message)
  }
}

/**
 * Bot 入群事件处理
 */
async function handleBotAdded(chatId) {
  console.log(`✨ Bot 已加入群聊: ${chatId}`)
  try {
    const sender = await service.getSender()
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
