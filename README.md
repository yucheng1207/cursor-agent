# Cursor Headless Agent

A lightweight containerized solution for running [Cursor](https://cursor.com) Headless CLI in Docker, with optional Feishu integration for team workflows.

**Use cases:**
- 🔍 Automated code analysis and reviews in CI/CD pipelines
- 🤖 Batch code processing tasks
- 💬 Feishu/Lark integration for team collaboration
- 🚀 Deployment-friendly headless execution

**Features:**
- ✅ Official Cursor CLI support
- ✅ Optional Feishu bot integration (WebSocket + HTTP modes)
- ✅ Docker & Podman support
- ✅ Simple environment variable configuration
- ✅ Readonly or read-write file access modes

---

## Quick Start

### 1. Prerequisites

- Docker or Podman
- Cursor API Key from [Cursor Dashboard](https://cursor.com/dashboard?tab=cloud-agents)

### 2. Setup

```bash
# Clone and setup
git clone <repo>
cd cursor-agent
cp .env.example .env

# Edit .env with your CURSOR_API_KEY
nano .env
```

### 3. Test Installation

```bash
# Check Cursor version
docker compose run --rm cursor-headless --version

# Analyze code (readonly)
docker compose run --rm cursor-headless -p --trust "What does this project do?"

# Modify code (with write access)
docker compose run --rm cursor-headless -p --trust --force "Add docstrings to all functions"
```

---

## Usage Modes

### Via docker compose (recommended)

```bash
# Readonly analysis
docker compose run --rm cursor-headless -p --trust "your prompt"

# Allow file modifications
docker compose run --rm cursor-headless -p --trust --force "your modification task"
```

### Via convenience script

```bash
chmod +x run-headless.sh
./run-headless.sh "your prompt"                    # readonly
CURSOR_FORCE=1 ./run-headless.sh "your task"      # write access
```

### Via docker run

```bash
docker run --rm \
  -e CURSOR_API_KEY="your-key" \
  -v "$(pwd):/workspace" \
  cursor-headless:latest \
  -p --force "your prompt"
```

### Common Options

| Option | Description |
|--------|-------------|
| `-p` `--print` | Non-interactive mode, output to stdout |
| `--force` / `--yolo` | Allow direct file modifications |
| `--mode ask` | Readonly mode (analysis only) |
| `--output-format json` | Structured JSON output |

---

## Feishu Integration

### Setup Feishu Bot

```bash
# 1. Configure environment
cp .env.example .env
# Edit .env: add FEISHU_APP_ID and FEISHU_APP_SECRET from https://open.feishu.cn/app

# 2. Install dependencies
npm install

# 3. Start Feishu bot service
docker compose up -d feishu-bot

# 4. View logs
docker compose logs -f feishu-bot
```

### Configure in Feishu

1. Go to [Feishu Open Platform](https://open.feishu.cn/app)
2. Create or select your bot application
3. Set webhook URL: `http://<your-server>:8080/webhook/feishu` (for HTTP mode)
   - Or select "Use long connection" for WebSocket mode
4. Subscribe to `im.message.receive_v1` event
5. Save and enable

### Usage

Mention the bot in Feishu:
```
@cursor-bot analyze this code for performance issues
```

**Optional: Set transport mode** (add to `.env`):
```bash
FEISHU_TRANSPORT=ws    # WebSocket (default, no public webhook needed)
FEISHU_TRANSPORT=http  # HTTP polling (requires public webhook URL)
```

For detailed setup, see [Feishu Integration Guide](./docs/feishu/FEISHU-INTEGRATION.md).

---

## Environment Variables

### Required

```bash
# Get from https://cursor.com/dashboard?tab=cloud-agents
CURSOR_API_KEY=your_cursor_api_key_here
```

### Optional: Feishu

```bash
# Get from https://open.feishu.cn/app
FEISHU_APP_ID=cli_xxxxxxxxxxxxxxxxxxxx
FEISHU_APP_SECRET=your_app_secret_here

# Transport mode: ws (default) or http
FEISHU_TRANSPORT=ws

# Debug logging
DEBUG_FEISHU=
LOG_LEVEL=info
```

### Optional: Proxy

```bash
HTTP_PROXY=http://proxy.company.com:8080
HTTPS_PROXY=http://proxy.company.com:8080
NO_PROXY=localhost,127.0.0.1
```

---

## Rules and Context

- `.claude/CLAUDE.md` - Project guidelines (auto-loaded)
- `AGENTS.md` - Agent configuration (auto-loaded)
- `.cursor/rules/` - Custom rules directory

Cursor CLI automatically loads these files for context.

---

## Advanced

### Build Custom Image

```bash
# Build with specific tag
docker build -t cursor-headless:v1.0 .

# Build with buildkit (faster caching)
DOCKER_BUILDKIT=1 docker build -t cursor-headless:latest .
```

### Use Custom npm/PyPI Registry

If using internal package mirrors:

```bash
# 1. Create config files (these are .gitignored for security)
cp config/npmrc.example config/npmrc
cp config/pip.conf.example config/pip.conf

# 2. Edit with your internal registry URLs
nano config/npmrc
nano config/pip.conf

# 3. Rebuild image
docker compose build
```

### Development Mode

```bash
# Mount current directory and run with hot-reload
docker compose run --rm -v "$(pwd):/workspace" cursor-headless -p --force "dev task"
```

---

## Security

⚠️ **Important:**
- ✅ Never commit `.env` to git (it's in `.gitignore`)
- ✅ Store API keys in `.env` or CI/CD secrets
- ✅ Use readonly mount (`-v path:/workspace:ro`) for analysis-only tasks
- ❌ Don't hardcode credentials in code or Dockerfile

**For Feishu:**
- Rotate `FEISHU_APP_SECRET` regularly
- Use environment variables or CI secrets (not hardcoded)
- Review container logs for unauthorized access attempts

---

## Documentation

| Document | Purpose |
|----------|---------|
| [Feishu Integration](./docs/feishu/FEISHU-INTEGRATION.md) | Complete Feishu setup guide |
| [Feishu Node.js Guide](./docs/feishu/FEISHU_NODEJS_INTEGRATION.md) | Node.js implementation details |
| [Migration Guide](./docs/migration/MIGRATION.md) | For migrating from other solutions |

---

## Troubleshooting

### "image not found"
```bash
# Rebuild the image
docker compose build
```

### "CURSOR_API_KEY is invalid"
```bash
# Verify the key format
cat .env | grep CURSOR_API_KEY

# Check Cursor Dashboard for valid keys
# https://cursor.com/dashboard?tab=cloud-agents
```

### "Cannot connect to Feishu"
```bash
# Check service is running
docker compose logs feishu-bot

# Verify webhook URL in Feishu settings matches your server

# Test webhook connectivity
curl -X POST http://localhost:8080/webhook/feishu \
  -H "Content-Type: application/json" \
  -d '{"type":"url_verification","challenge":"test"}'
```

### "Build fails: Unable to locate package"
```bash
# Rebuild without cache
docker compose build --no-cache
```

---

## Contributing

Contributions welcome! Please:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

See [CONTRIBUTING.md](./CONTRIBUTING.md) for guidelines.

---

## License

This project is licensed under the MIT License - see [LICENSE](./LICENSE) file for details.

---

## Resources

- **Cursor**: https://cursor.com
- **Cursor CLI Docs**: https://cursor.com/docs/cli/headless
- **Feishu Open Platform**: https://open.feishu.cn/
- **Docker**: https://docker.com
- **Podman**: https://podman.io

---

## Support

- **Issues**: [GitHub Issues](../../issues)
- **Discussions**: [GitHub Discussions](../../discussions)
- **Cursor Support**: https://cursor.com/support
