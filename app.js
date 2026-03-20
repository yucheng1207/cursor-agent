/**
 * Cursor Agent with Feishu Integration
 *
 * Bridges Feishu (Lark) messaging platform with Cursor Headless CLI
 * using feishu-agent-bridge npm package
 *
 * Transport modes (controlled by FEISHU_TRANSPORT):
 * - http: Feishu HTTP Webhook → Express → Cursor → Reply (public webhook required)
 * - ws: Feishu long connection → Cursor → Reply (no public URL needed)
 * - both: Both modes enabled (avoid duplicate event subscriptions in Feishu)
 */

import { createFeishuService } from 'feishu-agent-bridge'
import { exec } from 'child_process'
import { promisify } from 'util'
import { config as dotenvConfig } from 'dotenv'
import express from 'express'

// Load .env file
dotenvConfig()

const execAsync = promisify(exec)
const log = (msg) => console.log(`[${new Date().toISOString()}] ${msg}`)
const logError = (msg) => console.error(`[${new Date().toISOString()}] ❌ ${msg}`)
const logWarn = (msg) => console.warn(`[${new Date().toISOString()}] ⚠️  ${msg}`)

/** @returns {'http'|'ws'|'both'} */
function getFeishuTransport() {
  const value = (process.env.FEISHU_TRANSPORT || 'http').toLowerCase().trim()
  if (value === 'ws' || value === 'websocket' || value === 'long') return 'ws'
  if (value === 'both' || value === 'dual') return 'both'
  return 'http'
}

// Load configuration from environment variables
const config = {
  appId: process.env.FEISHU_APP_ID,
  appSecret: process.env.FEISHU_APP_SECRET,
  cursorApiKey: process.env.CURSOR_API_KEY,
  timeout: parseInt(process.env.CURSOR_TIMEOUT || '300000', 10), // 5 minutes default
  webhookPort: parseInt(process.env.WEBHOOK_PORT || '8080', 10),
  webhookPath: process.env.WEBHOOK_PATH || '/webhook/feishu',
  transport: getFeishuTransport(),
}

// Validate required configuration
const missingVars = []
if (!config.appId) missingVars.push('FEISHU_APP_ID')
if (!config.appSecret) missingVars.push('FEISHU_APP_SECRET')
if (!config.cursorApiKey) missingVars.push('CURSOR_API_KEY')

if (missingVars.length > 0) {
  logError(`Missing environment variables: ${missingVars.join(', ')}`)
  logError('Please set these variables in your .env file or environment')
  process.exit(1)
}

log('🚀 Starting Cursor Agent with Feishu integration...')

/**
 * Invokes Cursor Headless CLI to process a prompt
 * @param {string} prompt - The prompt to send to Cursor
 * @returns {Promise<string>} The CLI output
 * @throws {Error} If execution fails or times out
 */
async function callCursor(prompt) {
  log(`⚙️  Calling Cursor: ${prompt.substring(0, 100)}...`)

  try {
    const env = {
      ...process.env,
      CURSOR_API_KEY: config.cursorApiKey,
    }

    // Escape double quotes in prompt
    const escapedPrompt = prompt.replace(/"/g, '\\"')

    const { stdout, stderr } = await execAsync(
      `agent --trust "${escapedPrompt}"`,
      {
        env,
        timeout: config.timeout,
        maxBuffer: 10 * 1024 * 1024, // 10MB buffer
      }
    )

    if (stderr) {
      logWarn(`Cursor output: ${stderr.substring(0, 200)}`)
    }

    return stdout.trim()
  } catch (error) {
    if (error.killed) {
      throw new Error(`Cursor execution timeout (${config.timeout / 1000}s)`)
    }
    throw new Error(`Cursor execution failed: ${error.message}`)
  }
}

/**
 * Truncates long messages to fit Feishu limits
 * @param {string} text - The text to truncate
 * @param {number} maxLength - Maximum length (default 2000)
 * @returns {string} Truncated text with indicator if trimmed
 */
function truncateMessage(text, maxLength = 2000) {
  if (text.length <= maxLength) return text
  return text.substring(0, maxLength) + `\n\n... (truncated, total ${text.length} characters)`
}

/**
 * Handles incoming messages from Feishu
 * @param {Object} msgCtx - Message context object
 */
async function handleMessage(msgCtx) {
  log(`📨 Received message:`)
  log(`   From: ${msgCtx.chatId}`)
  log(`   Content: ${msgCtx.content.substring(0, 100)}...`)
  log(`   Should reply: ${msgCtx.shouldReply}`)

  // Only reply in group chats when mentioned, or always in direct chats
  if (!msgCtx.shouldReply) {
    log('👂 Group chat without mention, skipping')
    return
  }

  const sender = await global.service.getSender()

  try {
    // Send processing indicator
    await sender.sendText(msgCtx.chatId, '⏳ Processing...')

    // Call Cursor to process the request
    const result = await callCursor(msgCtx.content)

    // Truncate long output
    const response = truncateMessage(result)

    // Send result back
    await sender.sendText(msgCtx.chatId, response)
    log(`✅ Replied to ${msgCtx.chatId}`)
  } catch (error) {
    logError(`Failed to process message: ${error.message}`)

    // Send error message back to Feishu
    const errorMsg = `❌ Error: ${error.message}`
    try {
      await sender.sendText(msgCtx.chatId, errorMsg)
    } catch (sendError) {
      logError(`Failed to send error message: ${sendError.message}`)
    }
  }
}

/**
 * Handles bot added to group events
 * @param {string} chatId - The chat/group ID
 */
async function handleBotAdded(chatId) {
  log(`✨ Bot added to chat: ${chatId}`)
  try {
    const sender = await global.service.getSender()
    await sender.sendText(chatId, '👋 Hi! I\'m Cursor Agent Bot. Feel free to @ me with any questions!')
  } catch (error) {
    logError(`Failed to send welcome message: ${error.message}`)
  }
}

/**
 * Starts the Feishu Bot and HTTP server
 */
async function start() {
  try {
    // Create Feishu service (starts WebSocket client internally if ws/both mode)
    const service = await createFeishuService({
      appId: config.appId,
      appSecret: config.appSecret,
      transport: config.transport,
      onMessage: handleMessage,
      onBotAdded: handleBotAdded,
    })

    // Store in global scope for callbacks
    global.service = service

    log(`📡 Feishu transport mode: ${service.transport}`)

    // ========== HTTP Server ==========
    const app = express()
    app.use(express.json())

    // Health check endpoint (available in all modes)
    app.get('/health', (req, res) => {
      res.json({
        status: 'ok',
        feishuTransport: service.transport,
        timestamp: new Date().toISOString(),
      })
    })

    // Webhook endpoints (only for http/both modes)
    if (config.transport === 'ws') {
      log('💡 Pure WebSocket mode: In Feishu settings, select "Use long connection to receive events", no public URL needed')
    }

    if (config.transport === 'http' || config.transport === 'both') {
      // Feishu URL verification (GET with challenge query parameter)
      app.get(config.webhookPath, (req, res) => {
        const challenge = req.query.challenge
        if (challenge) {
          log('✓ Feishu URL verification (GET)')
          return res.type('application/json').json({ challenge })
        }
        return res.type('application/json').status(400).json({ code: -1, msg: 'missing challenge' })
      })

      // Feishu Webhook callback
      app.post(config.webhookPath, async (req, res) => {
        const sendJson = (obj) => res.type('application/json').json(obj)

        try {
          log('Received Feishu webhook')

          const payload = req.body || {}

          // URL verification (legacy: type + challenge)
          if (payload.type === 'url_verification' && payload.challenge) {
            log('✓ Feishu URL verification (POST, v1)')
            return sendJson({ challenge: payload.challenge })
          }

          // URL verification (Schema 2.0: header.event_type='url_verification')
          const eventTypeV2 = payload.header?.event_type
          if (payload.schema === '2.0' && eventTypeV2 === 'url_verification') {
            const ch = payload.event?.challenge ?? payload.challenge
            if (ch) {
              log('✓ Feishu URL verification (POST, schema 2.0)')
              return sendJson({ challenge: ch })
            }
          }

          // Event callback: compatible with legacy and Schema 2.0
          const isLegacyCallback = payload.type === 'event_callback'
          const isSchemaV2Event =
            payload.schema === '2.0' &&
            eventTypeV2 &&
            eventTypeV2 !== 'url_verification'

          if (isLegacyCallback || isSchemaV2Event) {
            const message = payload.event?.message
            const chatId = message?.chat_id || payload.event?.chat_id
            const chatType = message?.chat_type || payload.event?.chat_type || 'group'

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

                  log(`📬 Webhook text message: chat=${chatId}, type=${chatType}, len=${text.length}`)
                  handleMessage(msgCtx).catch(err => {
                    logError(`Failed to process webhook message: ${err.message}`)
                  })
                }
              } catch (err) {
                logError(`Failed to parse webhook message: ${err.message}`)
              }
            } else if (message && chatId) {
              log(`👂 Received non-text message or missing chat_id: type=${message.message_type}`)
            }

            // Feishu expects quick response
            return sendJson({ code: 0 })
          }

          logWarn(`Unknown request type: ${JSON.stringify({
            type: payload.type,
            schema: payload.schema,
            event_type: eventTypeV2,
          })}`)
          return sendJson({ code: -1, msg: 'unknown type' })
        } catch (error) {
          logError(`Webhook processing error: ${error.message}`)
          return res.type('application/json').status(500).json({ code: -1, msg: error.message })
        }
      })
    }

    // Start HTTP server
    const server = app.listen(config.webhookPort, () => {
      log(`✅ HTTP server started (port ${config.webhookPort})`)
      if (config.transport === 'http' || config.transport === 'both') {
        log(`   Webhook: http://localhost:${config.webhookPort}${config.webhookPath}`)
        log(`\n📋 Configure this URL in Feishu (use public IP or ngrok for remote access)`)
      }
      if (config.transport === 'ws') {
        log(`   Health check: http://localhost:${config.webhookPort}/health`)
      }
    })

    // Graceful shutdown
    const shutdown = async () => {
      log('\n📍 Shutdown signal received, gracefully exiting...')
      server.close(async () => {
        await service.shutdown()
        process.exit(0)
      })
    }

    process.on('SIGINT', shutdown)
    process.on('SIGTERM', shutdown)

    log('✅ Cursor Agent service started successfully')
  } catch (error) {
    logError(`Startup failed: ${error.message}`)
    process.exit(1)
  }
}

// Start the application
start()
