#!/bin/bash
# migrate-from-agent.sh
# 从 agent 项目自动迁移配置到 cursor-agent
# 使用方法：bash migrate-from-agent.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AGENT_DIR="${SCRIPT_DIR}/../agent"
CURSOR_AGENT_DIR="${SCRIPT_DIR}"

echo "🚀 OpenCode → Cursor-Agent 配置迁移脚本"
echo "================================================"
echo ""

# 检查源目录是否存在
if [ ! -d "$AGENT_DIR" ]; then
  echo "❌ 错误：找不到 agent 项目目录：$AGENT_DIR"
  echo "请确保在 cursor-agent 目录中运行此脚本"
  exit 1
fi

# 创建 config 目录
echo "📁 创建 config 目录..."
mkdir -p "$CURSOR_AGENT_DIR/config/plugins"

# 复制 npmrc
if [ -f "$AGENT_DIR/config/npmrc" ]; then
  echo "📋 复制 npmrc..."
  cp "$AGENT_DIR/config/npmrc" "$CURSOR_AGENT_DIR/config/npmrc"
  echo "   ✅ config/npmrc"
else
  echo "   ⚠️  agent/config/npmrc 不存在，跳过"
fi

# 复制 pip.conf
if [ -f "$AGENT_DIR/config/pip.conf" ]; then
  echo "📋 复制 pip.conf..."
  cp "$AGENT_DIR/config/pip.conf" "$CURSOR_AGENT_DIR/config/pip.conf"
  echo "   ✅ config/pip.conf"
else
  echo "   ⚠️  agent/config/pip.conf 不存在，跳过"
fi

# 复制飞书插件配置（可选）
if [ -f "$AGENT_DIR/config/plugins/feishu.json" ]; then
  echo "📋 复制飞书插件配置..."
  cp "$AGENT_DIR/config/plugins/feishu.json" "$CURSOR_AGENT_DIR/config/plugins/feishu.json"
  echo "   ✅ config/plugins/feishu.json"
else
  echo "   ⚠️  agent/config/plugins/feishu.json 不存在（可选）"
fi

# 复制 otel 配置（可选）
if [ -f "$AGENT_DIR/config/plugins/otel.json" ]; then
  echo "📋 复制 OTEL 配置..."
  cp "$AGENT_DIR/config/plugins/otel.json" "$CURSOR_AGENT_DIR/config/plugins/otel.json"
  echo "   ✅ config/plugins/otel.json"
else
  echo "   ⚠️  agent/config/plugins/otel.json 不存在（可选）"
fi

echo ""
echo "✅ 配置文件复制完成！"
echo ""
echo "📋 后续步骤："
echo "1. 编辑 Dockerfile：添加工具链依赖（见 MIGRATION.md）"
echo "2. 编辑 .env.example：添加企业环境变量"
echo "3. 编辑 docker-compose.yml：添加 env_file"
echo "4. 编辑 run-headless.sh：添加环境加载逻辑"
echo "5. 测试构建：docker build -t cursor-headless:v2 ."
echo ""
echo "📖 详细步骤请参考：./MIGRATION.md"
echo ""
