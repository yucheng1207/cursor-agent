#!/usr/bin/env bash
# 便捷脚本：用当前目录作为 workspace 跑 Cursor Headless
#
# ⚠️  建议使用 npm 命令（更易维护）：
#    npm run cursor "你的提示语"
#    npm run cursor:daemon
#    npm run cursor:exec "任务"
#
# 本脚本用法（传统）:
# 用法: ./run-headless.sh "你的 prompt"
# 常驻模式: ./run-headless.sh --daemon 启动容器，./run-headless.sh --exec "prompt" 在容器内执行，./run-headless.sh --stop-daemon 停止并删除容器
# 可选: CURSOR_FORCE=1 允许改文件；默认只读 (--mode ask)
# 本机优先用 Podman，未安装时用 Docker；远程部署直接用 docker compose 即可。

set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"
DAEMON_NAME="cursor-headless-daemon"

# 本机常用 Podman，远程常用 Docker；脚本优先 Podman
if command -v podman &>/dev/null; then
  CONTAINER_CMD="podman"
else
  CONTAINER_CMD="docker"
fi

# ========== 环境变量加载 =========
if [[ -f .env ]]; then
  set -a
  source .env
  set +a
  # 验证 .env 文件内容（调试用）
  # echo "✓ Loaded .env"
fi

# 验证必需的 API Key
if [[ -z "$CURSOR_API_KEY" ]]; then
  echo "❌ 错误: 请设置 CURSOR_API_KEY"
  echo "   操作: cp .env.example .env 并编辑填入 CURSOR_API_KEY"
  exit 1
fi

# 飞书集成检查（可选）
if [[ -n "$FEISHU_APP_ID" && -n "$FEISHU_APP_SECRET" ]]; then
  echo "✓ 飞书集成已启用"
fi

# ========== 常驻模式：启动后台容器（不删） ==========
if [[ "$1" == "--daemon" || "$1" == "-d" ]]; then
  _ensure_image() {
    if $CONTAINER_CMD compose version &>/dev/null 2>&1; then
      $CONTAINER_CMD compose build --profile cli cursor-headless 2>/dev/null || $CONTAINER_CMD build -t cursor-headless:latest .
    else
      $CONTAINER_CMD build -t cursor-headless:latest .
    fi
  }
  if $CONTAINER_CMD ps -a --format '{{.Names}}' 2>/dev/null | grep -qx "$DAEMON_NAME"; then
    if $CONTAINER_CMD ps --format '{{.Names}}' 2>/dev/null | grep -qx "$DAEMON_NAME"; then
      echo "✓ 常驻容器已在运行: $DAEMON_NAME"
    else
      echo "✓ 启动已存在的容器: $DAEMON_NAME"
      $CONTAINER_CMD start "$DAEMON_NAME"
    fi
  else
    _ensure_image
    echo "✓ 启动常驻容器: $DAEMON_NAME（不自动删除，可多次 --exec 使用）"

    # 构建环境变量列表（包括飞书）
    ENV_ARGS=(-e CURSOR_API_KEY="$CURSOR_API_KEY")
    [[ -n "$FEISHU_APP_ID" ]] && ENV_ARGS+=(-e FEISHU_APP_ID="$FEISHU_APP_ID")
    [[ -n "$FEISHU_APP_SECRET" ]] && ENV_ARGS+=(-e FEISHU_APP_SECRET="$FEISHU_APP_SECRET")
    [[ -n "$LOG_LEVEL" ]] && ENV_ARGS+=(-e LOG_LEVEL="$LOG_LEVEL")
    [[ -n "$HTTP_PROXY" ]] && ENV_ARGS+=(-e HTTP_PROXY="$HTTP_PROXY")
    [[ -n "$HTTPS_PROXY" ]] && ENV_ARGS+=(-e HTTPS_PROXY="$HTTPS_PROXY")
    [[ -n "$NO_PROXY" ]] && ENV_ARGS+=(-e NO_PROXY="$NO_PROXY")

    $CONTAINER_CMD run -d --name "$DAEMON_NAME" \
      "${ENV_ARGS[@]}" \
      -v "$(pwd):/workspace" \
      -v "$(pwd)/.logs:/workspace/.logs" \
      --entrypoint sleep \
      cursor-headless:latest infinity
  fi
  exit 0
fi

# ========== 常驻模式：停止并删除容器 ==========
if [[ "$1" == "--stop-daemon" ]]; then
  if $CONTAINER_CMD ps -a --format '{{.Names}}' 2>/dev/null | grep -qx "$DAEMON_NAME"; then
    $CONTAINER_CMD stop "$DAEMON_NAME" 2>/dev/null || true
    $CONTAINER_CMD rm "$DAEMON_NAME"
    echo "✓ 已停止并删除: $DAEMON_NAME"
  else
    echo "⚠️  容器不存在: $DAEMON_NAME"
  fi
  exit 0
fi

# ========== 常驻模式：在已运行的容器内执行 prompt ==========
if [[ "$1" == "--exec" ]]; then
  shift
  if [[ -z "$1" ]]; then
    echo "用法: $0 --exec \"你的 prompt\""
    exit 1
  fi
  if ! $CONTAINER_CMD ps --format '{{.Names}}' 2>/dev/null | grep -qx "$DAEMON_NAME"; then
    echo "❌ 错误: 常驻容器未运行，请先执行: $0 --daemon"
    exit 1
  fi
  EXEC_ARGS=(-p --trust "$1")
  if [[ -n "$CURSOR_FORCE" ]]; then
    EXEC_ARGS=(-p --trust --force "$1")
  else
    EXEC_ARGS=(-p --trust --mode ask "$1")
  fi
  $CONTAINER_CMD exec -it "$DAEMON_NAME" agent "${EXEC_ARGS[@]}"
  exit 0
fi

# ========== 帮助信息 ==========
if [[ -z "$1" ]]; then
  echo "Cursor Headless Agent - 企业增强版"
  echo ""
  echo "用法："
  echo "  $0 \"你的 prompt\"                      # 单次运行（分析代码）"
  echo "  $0 --daemon                              # 启动常驻容器（适合多个任务）"
  echo "  $0 --exec \"prompt\"                     # 在常驻容器内执行"
  echo "  $0 --stop-daemon                         # 停止并删除常驻容器"
  echo ""
  echo "示例："
  echo "  $0 'What does this project do?'"
  echo "  CURSOR_FORCE=1 $0 'Refactor src/foo.js'  # 允许修改文件"
  echo ""
  echo "飞书集成："
  echo "  编辑 .env 设置 FEISHU_APP_ID 和 FEISHU_APP_SECRET"
  echo ""
  exit 1
fi

# ========== 单次运行（默认：用完即删） ==========
ARGS=(-p --trust "$1")
if [[ -n "$CURSOR_FORCE" ]]; then
  ARGS=(-p --trust --force "$1")
else
  ARGS=(-p --trust --mode ask "$1")
fi

# 构建环境变量列表（包括飞书）
ENV_ARGS=(-e CURSOR_API_KEY="$CURSOR_API_KEY")
[[ -n "$FEISHU_APP_ID" ]] && ENV_ARGS+=(-e FEISHU_APP_ID="$FEISHU_APP_ID")
[[ -n "$FEISHU_APP_SECRET" ]] && ENV_ARGS+=(-e FEISHU_APP_SECRET="$FEISHU_APP_SECRET")
[[ -n "$LOG_LEVEL" ]] && ENV_ARGS+=(-e LOG_LEVEL="$LOG_LEVEL")
[[ -n "$HTTP_PROXY" ]] && ENV_ARGS+=(-e HTTP_PROXY="$HTTP_PROXY")
[[ -n "$HTTPS_PROXY" ]] && ENV_ARGS+=(-e HTTPS_PROXY="$HTTPS_PROXY")
[[ -n "$NO_PROXY" ]] && ENV_ARGS+=(-e NO_PROXY="$NO_PROXY")

# 优先用本地构建的镜像运行（避免 compose profile 问题）
if ! $CONTAINER_CMD image exists cursor-headless:latest 2>/dev/null; then
  $CONTAINER_CMD build -t cursor-headless:latest . >/dev/null 2>&1 || true
fi
$CONTAINER_CMD run --rm "${ENV_ARGS[@]}" \
  -v "$(pwd):/workspace" \
  -v "$(pwd)/.logs:/workspace/.logs" \
  --entrypoint agent \
  cursor-headless:latest "${ARGS[@]}"
