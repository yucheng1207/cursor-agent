#!/usr/bin/env bash
# 便捷脚本：用当前目录作为 workspace 跑 Cursor Headless
# 用法: ./run-headless.sh "你的 prompt"
# 可选: CURSOR_FORCE=1 允许改文件；默认只读 (--mode ask)
# 本机优先用 Podman，未安装时用 Docker；远程部署直接用 docker compose 即可。

set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# 本机常用 Podman，远程常用 Docker；脚本优先 Podman
# 若系统无 compose 插件（如仅装 Podman 未装 podman-compose），则用 build+run 回退
if command -v podman &>/dev/null; then
  CONTAINER_CMD="podman"
else
  CONTAINER_CMD="docker"
fi

if [[ -z "$1" ]]; then
  echo "用法: $0 \"你的 prompt\""
  echo "示例: $0 'What does this project do?'"
  echo "允许改文件: CURSOR_FORCE=1 $0 'Refactor src/foo.js'"
  exit 1
fi

if [[ -f .env ]]; then
  set -a
  source .env
  set +a
fi

if [[ -z "$CURSOR_API_KEY" ]]; then
  echo "错误: 请设置 CURSOR_API_KEY（复制 .env.example 为 .env 并填入）"
  exit 1
fi

ARGS=(-p --trust "$1")
if [[ -n "$CURSOR_FORCE" ]]; then
  ARGS=(-p --trust --force "$1")
else
  ARGS=(-p --trust --mode ask "$1")
fi

# 优先 compose；若无 compose 插件则用 build + run（兼容仅装 Podman 未装 compose 的本机）
if $CONTAINER_CMD compose version &>/dev/null 2>&1; then
  $CONTAINER_CMD compose run --rm cursor-headless "${ARGS[@]}"
else
  $CONTAINER_CMD build -t cursor-headless . >/dev/null 2>&1 || true
  $CONTAINER_CMD run --rm -e CURSOR_API_KEY="$CURSOR_API_KEY" \
    -v "$(pwd):/workspace" \
    cursor-headless:latest "${ARGS[@]}"
fi
