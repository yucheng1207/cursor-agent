#!/usr/bin/env bash
# Cursor Headless CLI runner
# 用法: npm run cursor "your prompt"
# 或: scripts/cursor-headless.sh "your prompt"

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

# 验证必需的 API Key
if [[ -z "$CURSOR_API_KEY" ]]; then
  echo "❌ 错误: 请设置 CURSOR_API_KEY"
  echo "   操作: cp .env.example .env 并编辑填入 CURSOR_API_KEY"
  exit 1
fi

# 检查是否使用--daemon模式
if [[ "$1" == "--daemon" || "$1" == "-d" ]]; then
  shift
  DAEMON_NAME="cursor-headless-daemon"

  # 检查镜像是否存在
  if ! $CONTAINER_CMD image exists cursor-headless:latest 2>/dev/null; then
    echo "🔨 构建镜像..."
    $CONTAINER_CMD build -t cursor-headless:latest . >/dev/null 2>&1
  fi

  # 检查容器是否已运行
  if $CONTAINER_CMD ps -a --format '{{.Names}}' 2>/dev/null | grep -qx "$DAEMON_NAME"; then
    if $CONTAINER_CMD ps --format '{{.Names}}' 2>/dev/null | grep -qx "$DAEMON_NAME"; then
      echo "✓ 常驻容器已在运行: $DAEMON_NAME"
    else
      echo "🚀 启动已存在的容器: $DAEMON_NAME"
      $CONTAINER_CMD start "$DAEMON_NAME"
    fi
  else
    echo "🚀 启动常驻容器: $DAEMON_NAME"

    ENV_ARGS=(-e CURSOR_API_KEY="$CURSOR_API_KEY")
    [[ -n "$FEISHU_APP_ID" ]] && ENV_ARGS+=(-e FEISHU_APP_ID="$FEISHU_APP_ID")
    [[ -n "$FEISHU_APP_SECRET" ]] && ENV_ARGS+=(-e FEISHU_APP_SECRET="$FEISHU_APP_SECRET")
    [[ -n "$LOG_LEVEL" ]] && ENV_ARGS+=(-e LOG_LEVEL="$LOG_LEVEL")

    $CONTAINER_CMD run -d --name "$DAEMON_NAME" \
      "${ENV_ARGS[@]}" \
      -v "$PROJECT_DIR:/workspace" \
      -v "$PROJECT_DIR/.logs:/workspace/.logs" \
      --entrypoint sleep \
      cursor-headless:latest infinity
  fi

  echo "✓ 容器已就绪，使用 'npm run cursor -- --exec \"your prompt\"' 执行任务"
  exit 0
fi

# 检查是否使用--exec模式（在daemon中执行）
if [[ "$1" == "--exec" || "$1" == "-e" ]]; then
  shift
  if [[ -z "$1" ]]; then
    echo "用法: npm run cursor -- --exec \"your prompt\""
    exit 1
  fi

  DAEMON_NAME="cursor-headless-daemon"
  if ! $CONTAINER_CMD ps --format '{{.Names}}' 2>/dev/null | grep -qx "$DAEMON_NAME"; then
    echo "❌ 错误: 常驻容器未运行"
    echo "   操作: npm run cursor -- --daemon"
    exit 1
  fi

  EXEC_ARGS=(-p --trust --mode ask "$1")
  if [[ -n "$CURSOR_FORCE" ]]; then
    EXEC_ARGS=(-p --trust --force "$1")
  fi

  $CONTAINER_CMD exec -it "$DAEMON_NAME" agent "${EXEC_ARGS[@]}"
  exit 0
fi

# 检查是否停止daemon
if [[ "$1" == "--stop" ]]; then
  DAEMON_NAME="cursor-headless-daemon"
  if $CONTAINER_CMD ps -a --format '{{.Names}}' 2>/dev/null | grep -qx "$DAEMON_NAME"; then
    echo "⏹️  停止容器: $DAEMON_NAME"
    $CONTAINER_CMD stop "$DAEMON_NAME" 2>/dev/null || true
    $CONTAINER_CMD rm "$DAEMON_NAME" 2>/dev/null || true
    echo "✓ 已停止并删除"
  else
    echo "⚠️  容器不存在"
  fi
  exit 0
fi

# 如果没有参数，显示帮助
if [[ -z "$1" ]]; then
  echo "Cursor Headless Agent"
  echo ""
  echo "用法："
  echo "  npm run cursor \"your prompt\"              # 单次分析（完成后自动清理）"
  echo "  npm run cursor -- --daemon                  # 启动常驻容器"
  echo "  npm run cursor -- --exec \"your prompt\"    # 在常驻容器内执行"
  echo "  npm run cursor -- --stop                    # 停止常驻容器"
  echo ""
  echo "示例："
  echo "  npm run cursor \"What does this project do?\""
  echo "  CURSOR_FORCE=1 npm run cursor \"Refactor src/foo.js\""
  echo ""
  exit 0
fi

# 单次运行模式（默认）
if ! $CONTAINER_CMD image exists cursor-headless:latest 2>/dev/null; then
  echo "🔨 构建镜像..."
  $CONTAINER_CMD build -t cursor-headless:latest . >/dev/null 2>&1
fi

ARGS=(-p --trust --mode ask "$1")
if [[ -n "$CURSOR_FORCE" ]]; then
  ARGS=(-p --trust --force "$1")
fi

ENV_ARGS=(-e CURSOR_API_KEY="$CURSOR_API_KEY")
[[ -n "$FEISHU_APP_ID" ]] && ENV_ARGS+=(-e FEISHU_APP_ID="$FEISHU_APP_ID")
[[ -n "$FEISHU_APP_SECRET" ]] && ENV_ARGS+=(-e FEISHU_APP_SECRET="$FEISHU_APP_SECRET")
[[ -n "$LOG_LEVEL" ]] && ENV_ARGS+=(-e LOG_LEVEL="$LOG_LEVEL")

$CONTAINER_CMD run --rm "${ENV_ARGS[@]}" \
  -v "$PROJECT_DIR:/workspace" \
  -v "$PROJECT_DIR/.logs:/workspace/.logs" \
  --entrypoint agent \
  cursor-headless:latest "${ARGS[@]}"
