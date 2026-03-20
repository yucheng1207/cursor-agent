# Contributing to Cursor Headless Agent

Thank you for your interest in contributing! This document provides guidelines and instructions for contributing to the project.

## Code of Conduct

- Be respectful and inclusive
- Welcome diverse perspectives
- Focus on constructive feedback
- Report issues responsibly

## Getting Started

### Prerequisites

- Docker or Podman
- Node.js 18+ (for local development)
- Git

### Local Development

```bash
# Clone the repository
git clone https://github.com/yourusername/cursor-agent.git
cd cursor-agent

# Setup environment
cp .env.example .env
# Edit .env with test API keys (never commit real credentials)

# Install dependencies
npm install

# Build image
docker compose build

# Test locally
./run-headless.sh "test prompt"
```

## Making Changes

### 1. Create a Feature Branch

```bash
git checkout -b feature/your-feature-name
# or for bug fixes:
git checkout -b fix/bug-description
```

### 2. Make Your Changes

- Keep commits atomic and well-described
- Update tests and documentation
- Follow existing code style
- Never commit secrets or credentials

### 3. Testing

```bash
# Build and test the Docker image
docker compose build
docker compose run --rm cursor-headless --version

# Test Feishu integration (if modified)
docker compose up -d feishu-bot
docker compose logs -f feishu-bot
docker compose down

# Lint shell scripts
shellcheck run-headless.sh
```

### 4. Commit and Push

```bash
git add .
git commit -m "feat: add your feature description"
# or: git commit -m "fix: describe the bug fix"

git push origin feature/your-feature-name
```

### 5. Create a Pull Request

- Provide a clear description of changes
- Reference any related issues
- Include test results
- Update README if needed

## Contribution Areas

We welcome contributions in these areas:

### 🐛 Bug Reports
- Use GitHub Issues to report bugs
- Include steps to reproduce
- Provide version and environment details
- Include error logs/output

### 🚀 Features
- Discuss major features in Issues first
- Keep scope focused
- Document new features
- Add tests if applicable

### 📚 Documentation
- Fix typos and unclear explanations
- Add examples and use cases
- Improve language clarity
- Update API documentation

### ⚡ Performance
- Profile and measure improvements
- Document performance gains
- Keep security impact in mind

## Code Style

### Dockerfile
```dockerfile
# Use descriptive comments
# Format: RUN apt-get update && apt-get install -y X && apt-get clean
# Always clean up package cache
```

### Shell Scripts
```bash
#!/bin/bash
set -euo pipefail  # Exit on error

# Clear comments explaining complex logic
local variable_name=""  # Clear naming

# Error handling
if [[ ! -f "$file" ]]; then
  echo "Error: File not found" >&2
  exit 1
fi
```

### JavaScript/Node.js
```javascript
// Clear variable names and comments
const apiKey = process.env.CURSOR_API_KEY;

// Error handling
if (!apiKey) {
  throw new Error('CURSOR_API_KEY environment variable is required');
}

// Async/await over callbacks
async function sendMessage(text) {
  try {
    const response = await feishuService.send(text);
    return response;
  } catch (error) {
    console.error('Failed to send message:', error);
    throw error;
  }
}
```

### Markdown
```markdown
# Clear headings
- Use descriptive lists
- Include code examples
- Include helpful links
```

## Security

### Important
- ❌ Never commit `.env` files with real credentials
- ❌ Never hardcode API keys
- ✅ Use placeholder values in examples
- ✅ Report security issues privately

### Reporting Security Issues
Please report security vulnerabilities to [SECURITY.md](./SECURITY.md) or email security@example.com instead of using issues.

## Documentation

When contributing, update relevant documentation:

- **New features**: Add to README.md or create docs/feature-name.md
- **Configuration changes**: Update .env.example and docs
- **Breaking changes**: Update CHANGELOG and migration guides
- **API changes**: Update docstrings and examples

## Testing Checklist

Before submitting a PR:

- [ ] Code builds without errors
- [ ] Docker image builds successfully
- [ ] Basic functionality tested
- [ ] Tests pass (if applicable)
- [ ] No hardcoded secrets or credentials
- [ ] Documentation updated
- [ ] Code follows style guidelines
- [ ] Commit messages are clear and descriptive

## Review Process

1. **Automated checks**: CI/CD pipeline runs
   - Docker build verification
   - Lint checks (if configured)
   - Security scanning

2. **Code review**: Maintainers review changes
   - Architecture and design
   - Security implications
   - Code quality
   - Test coverage

3. **Approval and merge**: Once approved, changes are merged

## Questions?

- Check existing [GitHub Issues](../../issues)
- Browse [GitHub Discussions](../../discussions)
- Review [documentation](./docs/)

## License

By contributing to this project, you agree that your contributions will be licensed under its MIT License.

---

**Thank you for contributing!** ❤️
