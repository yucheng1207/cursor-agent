#!/usr/bin/env bash
# Feishu Bot runner
# 用法: npm run feishu-bot
# 或: scripts/feishu-bot.sh

set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_DIR"

# 检测容器运行时（优先 podman）
if command -v podman &>/dev/null; then
  CONTAINER_CMD="podman"
elif command -v docker &>/dev/null; then
  CONTAINER_CMD="docker"
else
  echo "❌ 错误: 未找到 podman 或 docker，请先安装"
  exit 1
fi

# 加载环境变量
if [[ -f .env ]]; then
  set -a
  source .env
  set +a
fi

# 验证必需的配置
if [[ -z "$CURSOR_API_KEY" ]]; then
  echo "❌ 错误: 请设置 CURSOR_API_KEY"
  echo "   操作: cp .env.example .env 并编辑填入 CURSOR_API_KEY"
  exit 1
fi

if [[ -z "$FEISHU_APP_ID" || -z "$FEISHU_APP_SECRET" ]]; then
  echo "❌ 错误: 飞书集成需要 FEISHU_APP_ID 和 FEISHU_APP_SECRET"
  echo "   操作: 编辑 .env 填入飞书应用凭证"
  echo "   参考: https://open.feishu.cn/app"
  exit 1
fi

# 处理命令
case "${1:-}" in
  --stop)
    echo "⏹️  停止飞书机器人..."
    if $CONTAINER_CMD compose ps 2>/dev/null | grep -q feishu-bot; then
      $CONTAINER_CMD compose down
      echo "✓ 已停止"
    else
      echo "ℹ️  服务未运行"
    fi
    exit 0
    ;;
  --logs)
    echo "📋 查看飞书机器人日志..."
    $CONTAINER_CMD compose logs -f feishu-bot
    exit 0
    ;;
  --status)
    echo "📊 飞书机器人状态："
    $CONTAINER_CMD compose ps feishu-bot
    exit 0
    ;;
  *)
    ;;
esac

# 检查镜像
if ! $CONTAINER_CMD image exists cursor-headless:latest 2>/dev/null; then
  echo "🔨 构建镜像..."
  $CONTAINER_CMD build -t cursor-headless:latest . >/dev/null 2>&1
fi

# 启动飞书机器人服务
echo "🚀 启动飞书机器人服务..."
echo "   CURSOR_API_KEY: ${CURSOR_API_KEY:0:10}..."
echo "   FEISHU_APP_ID: $FEISHU_APP_ID"
echo ""

# 构建环境变量
ENV_ARGS=(
  -e CURSOR_API_KEY="$CURSOR_API_KEY"
  -e FEISHU_APP_ID="$FEISHU_APP_ID"
  -e FEISHU_APP_SECRET="$FEISHU_APP_SECRET"
)

[[ -n "$FEISHU_TRANSPORT" ]] && ENV_ARGS+=(-e FEISHU_TRANSPORT="$FEISHU_TRANSPORT")
[[ -n "$LOG_LEVEL" ]] && ENV_ARGS+=(-e LOG_LEVEL="$LOG_LEVEL")
[[ -n "$DEBUG_FEISHU" ]] && ENV_ARGS+=(-e DEBUG_FEISHU="$DEBUG_FEISHU")
[[ -n "$WEBHOOK_PORT" ]] && ENV_ARGS+=(-e WEBHOOK_PORT="$WEBHOOK_PORT")
[[ -n "$HTTP_PROXY" ]] && ENV_ARGS+=(-e HTTP_PROXY="$HTTP_PROXY")
[[ -n "$HTTPS_PROXY" ]] && ENV_ARGS+=(-e HTTPS_PROXY="$HTTPS_PROXY")

# 检查是否使用docker compose
if $CONTAINER_CMD compose version &>/dev/null 2>&1; then
  echo "使用 docker compose 启动..."
  $CONTAINER_CMD compose up -d feishu-bot
  echo ""
  echo "✓ 飞书机器人已启动"
  echo ""
  echo "📡 查看日志: npm run feishu-bot:logs"
  echo "📊 查看状态: npm run feishu-bot:status"
  echo "⏹️  停止服务: npm run feishu-bot:stop"
else
  echo "使用 podman/docker run 启动..."
  $CONTAINER_CMD run -d --name feishu-bot \
    "${ENV_ARGS[@]}" \
    -p 8080:8080 \
    -v "$PROJECT_DIR:/workspace" \
    -v "$PROJECT_DIR/.logs:/workspace/.logs" \
    --entrypoint node \
    cursor-headless:latest app.js

  echo ""
  echo "✓ 飞书机器人已启动 (PID: $!)"
  echo ""
  echo "📡 服务地址: http://localhost:8080"
  echo "💬 Webhook 路径: /webhook/feishu"
fi
