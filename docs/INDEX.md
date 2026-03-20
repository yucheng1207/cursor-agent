# Cursor Agent 文档中心

本目录包含所有 cursor-agent 项目文档。

**约定**：除仓库根目录 `README.md` 外，**新增文档放在 `docs/` 子目录**，勿在根目录堆 `.md`。详见 [`README.md`](./README.md)。

---

## 📖 文档结构

```
docs/
├── INDEX.md                          ← 本文件（文档导航）
├── migration/                        ← 迁移相关文档
│   ├── MIGRATION.md                  ← 完整迁移指南（必读）
│   └── MIGRATION-OVERVIEW.md         ← 迁移导航和快速参考
└── feishu/                           ← 飞书集成文档
    ├── FEISHU-INTEGRATION.md         ← 飞书集成使用指南
    ├── FEISHU-INTEGRATION-SUMMARY.md ← 集成完成总结
    └── FEISHU_NODEJS_INTEGRATION.md  ← feishu-agent-bridge npm / Node.js 集成指南
```

---

## 🚀 快速开始路径

### 场景 1：我是新用户，想快速了解这个项目

1. 阅读根目录 [`README.md`](../README.md) 的"快速开始"部分
2. 查看 [`migration/MIGRATION-OVERVIEW.md`](./migration/MIGRATION-OVERVIEW.md) 了解项目能力

### 场景 2：我想从 OpenCode 迁移功能到 cursor-agent

1. 首先阅读 [`migration/MIGRATION-OVERVIEW.md`](./migration/MIGRATION-OVERVIEW.md) 了解迁移概况
2. 然后阅读 [`migration/MIGRATION.md`](./migration/MIGRATION.md) 获取详细实施步骤
3. 按"迁移检查清单"逐步执行

### 场景 3：我想配置飞书集成

1. 快速开始：[`feishu/FEISHU-INTEGRATION.md`](./feishu/FEISHU-INTEGRATION.md) 的"快速开始"部分（3 步）
2. 详细配置：阅读"环境变量详解"和"配置文件说明"
3. 常见问题：查看"常见问题"解决具体问题
4. 查看完成总结：[`feishu/FEISHU-INTEGRATION-SUMMARY.md`](./feishu/FEISHU-INTEGRATION-SUMMARY.md)

### 场景 4：我遇到问题，需要故障排查

1. 查看对应功能的文档中的"故障排查"部分
   - 迁移相关：[`migration/MIGRATION.md`](./migration/MIGRATION.md#故障排查) → 搜索"故障排查"
   - 飞书相关：[`feishu/FEISHU-INTEGRATION.md`](./feishu/FEISHU-INTEGRATION.md#故障排查)

---

## 📑 文档详情

### migration/ 目录

**用途**：OpenCode（agent 项目）功能迁移到 cursor-agent

| 文件 | 大小 | 内容 | 推荐阅读 |
|------|------|------|--------|
| **MIGRATION-OVERVIEW.md** | 6KB | 迁移概况、文件矩阵、快速参考 | ⭐⭐⭐ 优先 |
| **MIGRATION.md** | 14KB | 详细迁移方案、步骤、FAQ、故障排查 | ⭐⭐⭐ 必读 |

**关键内容**：
- 两种迁移方案（最小化 vs 完整）
- 支持的功能列表（能迁移 vs 不能迁移）
- 企业工具链（npmrc, pip.conf, Node.js, Python, 工具）
- 环境变量系统
- 安全最佳实践

### feishu/ 目录

**用途**：飞书集成配置和使用

| 文件 | 大小 | 内容 | 推荐阅读 |
|------|------|------|--------|
| **FEISHU-INTEGRATION.md** | 8.8KB | 集成指南、快速开始、配置详解、示例、FAQ、故障排查 | ⭐⭐⭐ 优先 |
| **FEISHU-INTEGRATION-SUMMARY.md** | 9.7KB | 集成完成总结、改进指标、安全措施、提交建议 | ⭐⭐ 参考 |
| **FEISHU_NODEJS_INTEGRATION.md** | — | feishu-agent-bridge npm、Node 与 Python 版对比、`FEISHU_TRANSPORT` | ⭐⭐ 开发参考 |

**关键内容**：
- 3 步快速开始
- 环境变量详细说明
- 配置文件说明（feishu.json）
- 3 种运行模式（单次、修改、常驻）
- CI/CD 集成示例（GitLab/GitHub）
- 常见问题和解决方案
- 安全最佳实践

---

## 🔗 相关文件

### 项目根目录

- [`README.md`](../README.md) - 项目主文档（快速开始、基本使用；**唯一**应在根目录长期保留的说明文档）
- `.env.example` - 环境变量模板
- `Dockerfile` - 容器镜像定义
- `docker-compose.yml` - 容器编排配置
- `run-headless.sh` - 便捷启动脚本

### AI 代理指导

- [`.claude/claude.md`](../.claude/claude.md) - 为 Claude Code 提供的工作指导

---

## 📊 文档地图

```
用户场景                          推荐文档路径
─────────────────────────────────────────────────────
新用户快速开始                    README.md → MIGRATION-OVERVIEW.md
配置飞书集成                      FEISHU-INTEGRATION.md (快速开始)
Node.js + feishu-agent-bridge           FEISHU_NODEJS_INTEGRATION.md
实施功能迁移                      MIGRATION.md (按检查清单)
排查迁移问题                      MIGRATION.md (故障排查)
排查飞书问题                      FEISHU-INTEGRATION.md (故障排查)
CI/CD 集成示例                    FEISHU-INTEGRATION.md (常见问题)
安全最佳实践                      FEISHU-INTEGRATION.md (最佳实践)
性能优化建议                      MIGRATION.md (性能指标)
```

---

## 💡 使用建议

### ✅ 推荐做法

1. **第一次阅读**：按推荐顺序读（OVERVIEW → 详细文档）
2. **快速查找**：使用文档中的目录和搜索功能（Ctrl+F）
3. **遇到问题**：先查看相应文档的"常见问题"或"故障排查"部分
4. **实施任务**：按清单逐项完成，避免遗漏

### ❌ 避免做法

1. 不要跳过概览直接读详细文档
2. 不要忽略"安全"和"最佳实践"部分
3. 不要在多个文档间切换，应从头到尾完成一个主题

---

## 🔄 文档维护

### 最后更新

| 文件 | 更新日期 | 状态 |
|------|---------|------|
| MIGRATION-OVERVIEW.md | 2026-03-18 | ✅ 活跃 |
| MIGRATION.md | 2026-03-18 | ✅ 活跃 |
| FEISHU-INTEGRATION.md | 2026-03-18 | ✅ 活跃 |
| FEISHU-INTEGRATION-SUMMARY.md | 2026-03-18 | ✅ 活跃 |
| FEISHU_NODEJS_INTEGRATION.md | 2026-03-20 | ✅ 活跃（由根目录迁入 `docs/feishu/`） |

### 版本历史

- **v1.1** (2026-03-20)：`FEISHU_NODEJS_INTEGRATION.md` 迁入 `docs/feishu/`；新增 `docs/README.md` 约定说明
- **v1.0** (2026-03-18)：初始文档创建和重组
  - 将文档从根目录迁移到 `docs/` 下
  - 创建文档导航和索引

---

## 📞 获取帮助

### 查找帮助的顺序

1. **快速查询** → 本文件（INDEX.md）的文档地图
2. **具体问题** → 对应文档的"常见问题"部分
3. **故障排查** → 对应文档的"故障排查"部分
4. **最佳实践** → 对应文档的"最佳实践"部分

### 常见问题关键词

| 问题类型 | 查看文档 |
|---------|--------|
| 如何开始使用？ | MIGRATION-OVERVIEW.md |
| 哪些功能可以迁移？ | MIGRATION.md (功能矩阵) |
| 如何配置飞书？ | FEISHU-INTEGRATION.md (快速开始) |
| 构建失败怎么办？ | MIGRATION.md (故障排查) |
| 飞书凭证错误？ | FEISHU-INTEGRATION.md (常见问题) |
| 如何在 CI/CD 中集成？ | FEISHU-INTEGRATION.md (常见问题 Q3) |
| feishu-agent-bridge npm / Node 集成？ | FEISHU_NODEJS_INTEGRATION.md |

---

**文档中心版本**：v1.1
**最后更新**：2026-03-20
**维护状态**：✅ 活跃
