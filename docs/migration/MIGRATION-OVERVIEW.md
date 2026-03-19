# 迁移文档总览

本文档列出了为 cursor-agent 项目创建的所有迁移相关文件和资源。

## 📚 创建的文件

### 1. **MIGRATION.md** - 核心迁移指南
**位置**：`/Users/zhang/Code/Trip/ai-project/cursor-agent/MIGRATION.md`

**用途**：
- 完整的 OpenCode → Cursor-Agent 功能迁移分析
- 可迁移、部分可迁移、不可迁移功能矩阵
- 两套实施方案（方案 A：最小化迁移 / 方案 B：完整迁移）
- 详细的迁移步骤与检查清单
- 风险评估与回滚计划
- 常见问题解答

**何时使用**：
- 了解迁移的完整情况
- 规划具体实施步骤
- 查询常见问题答案

**读取时间**：15-20 分钟

---

### 2. **.claude/claude.md** - AI 代理工作指导
**位置**：`/Users/zhang/Code/Trip/ai-project/cursor-agent/.claude/claude.md`

**用途**：
- 为 Claude Code AI 代理提供项目上下文
- 列出当前任务清单与优先级
- 常见 AI 代理任务的工作流程
- 故障排查与最佳实践
- 性能优化建议

**何时使用**：
- AI 代理执行具体迁移任务时
- 需要快速了解项目架构时
- 查询常见问题与最佳实践

**特点**：
- 包含清晰的"任务触发词"（如 `migrate configs from agent`）
- 每个任务有具体步骤与验证标准
- 与 MIGRATION.md 交叉引用

---

### 3. **migrate-from-agent.sh** - 自动化迁移脚本
**位置**：`/Users/zhang/Code/Trip/ai-project/cursor-agent/migrate-from-agent.sh`

**用途**：
- 自动复制 agent 项目中的配置文件到 cursor-agent
- 省去手动 `cp` 命令
- 提供清晰的迁移进度反馈

**快速使用**：
```bash
cd /Users/zhang/Code/Trip/ai-project/cursor-agent
bash migrate-from-agent.sh
```

**复制的文件**：
- config/npmrc
- config/pip.conf
- config/plugins/feishu.json（可选）
- config/plugins/otel.json（可选）

---

### 4. **README.md** - 已更新
**位置**：`/Users/zhang/Code/Trip/ai-project/cursor-agent/README.md`

**变更**：
- 添加了"企业功能迁移"章节
- 链接到 MIGRATION.md 文档
- 提醒用户参考迁移指南获取企业配置

---

## 🗺️ 文档阅读路径

### 路径 1：快速了解
```
README.md 的"企业功能迁移"章节
    ↓
MIGRATION.md 的"迁移可行性矩阵"
    ↓
MIGRATION.md 的"方案 A"或"方案 B"
```

### 路径 2：自动执行迁移
```
1. bash migrate-from-agent.sh        # 自动复制配置
2. 读 MIGRATION.md"步骤 2-5"          # 手动更新 Dockerfile 等
3. 按 MIGRATION.md"测试迁移"验证      # 验证正确性
```

### 路径 3：AI 代理执行任务
```
Claude Code 读 .claude/claude.md
    ↓
找到匹配的"常见 AI 代理任务"
    ↓
按任务提供的步骤执行
    ↓
参考 MIGRATION.md 获取详细信息
```

### 路径 4：调试问题
```
遇到问题
    ↓
查 MIGRATION.md 的"已知限制"或"常见问题"
    ↓
查 .claude/claude.md 的"故障排查"
    ↓
验证 Dockerfile/docker-compose.yml/run-headless.sh
```

---

## 📋 迁移清单速查

### ✅ 必做（方案 A - 高优先级）

- [ ] 阅读 MIGRATION.md"概述"部分
- [ ] 运行 `bash migrate-from-agent.sh` 复制配置
- [ ] 按 MIGRATION.md 步骤 2-6 更新 Dockerfile
- [ ] 按 MIGRATION.md 步骤 2-6 更新 .env.example
- [ ] 按 MIGRATION.md 步骤 2-6 更新 docker-compose.yml
- [ ] 按 MIGRATION.md 步骤 2-6 更新 run-headless.sh
- [ ] 按 MIGRATION.md"测试迁移"验证
- [ ] Git commit：`feat: migrate OpenCode configs from agent project`

**预估时间**：2-3 小时

### 🟡 可选（方案 B - 中优先级）

- [ ] 复制飞书插件配置
- [ ] 添加 Node.js 支持（Dockerfile）
- [ ] 实现结构化日志输出
- [ ] Git commit：`feat: complete OpenCode feature migration`

**预估时间**：2-3 小时（可分次执行）

---

## 🔍 文件关键词速查

| 关键词 | 找文件 | 位置 |
|-------|-------|------|
| 迁移步骤 | MIGRATION.md | "迁移方案详解"章节 |
| 配置文件 | MIGRATION.md | "配置文件参考"章节 |
| 故障排查 | .claude/claude.md | "故障排查"章节 |
| 常见问题 | MIGRATION.md | "常见问题"章节 |
| 任务清单 | .claude/claude.md | "迁移状态与任务"章节 |
| 测试命令 | MIGRATION.md | "测试迁移"小节 |
| 风险评估 | MIGRATION.md | "风险评估"章节 |

---

## 🔗 内外部资源

### 项目内部

- `../agent/config/npmrc` - npm 镜像源配置
- `../agent/config/pip.conf` - PyPI 源配置
- `../agent/config/plugins/feishu.json` - 飞书集成配置
- `../agent/Dockerfile` - OpenCode 构建参考
- `../agent-server/CLAUDE.md` - 支付代理示例（AI 架构参考）

### 外部资源

- [Cursor CLI 文档](https://cursor.com/docs/cli/headless)
- [Cursor Dashboard](https://cursor.com/dashboard?tab=cloud-agents)
- [Docker 官方文档](https://docs.docker.com/reference/)
- [docker-compose 参考](https://docs.docker.com/compose/compose-file/)

---

## 📞 快速帮助

**Q：我应该从哪里开始？**
A：读 README.md 的"企业功能迁移"章节，然后打开 MIGRATION.md

**Q：迁移需要多长时间？**
A：方案 A（必做）2-3 小时；方案 B（可选）另加 2-3 小时

**Q：我想自动执行迁移？**
A：运行 `bash migrate-from-agent.sh`，然后按 MIGRATION.md 完成剩余步骤

**Q：有什么风险吗？**
A：查看 MIGRATION.md 的"风险评估"和"已知限制与注意事项"部分

**Q：我是 AI 代理，该如何处理迁移任务？**
A：查看 .claude/claude.md 的"常见 AI 代理任务"部分

---

## 📊 文档维护

| 文件 | 维护者 | 最后更新 | 下次审查 |
|------|-------|---------|---------|
| MIGRATION.md | Claude Code | 2026-03-18 | 迁移完成后 |
| .claude/claude.md | Claude Code | 2026-03-18 | 迁移完成后 |
| migrate-from-agent.sh | 自动化脚本 | 2026-03-18 | 配置结构变化时 |
| README.md | 项目维护者 | 2026-03-18 | 功能变更时 |

---

## 版本历史

| 版本 | 日期 | 变更 |
|------|------|------|
| v1.0 | 2026-03-18 | 初始创建，包含 MIGRATION.md、.claude/claude.md、migrate-from-agent.sh |

---

**用途**：cursor-agent 项目迁移文档总览
**最后更新**：2026-03-18
**状态**：活跃
