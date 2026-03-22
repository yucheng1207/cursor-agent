# Cursor Headless CLI Container
# This Dockerfile creates a lightweight container for running Cursor Headless Agent
# with optional support for Feishu integration and enterprise tools.
#
# Build: docker build -t cursor-headless:latest .
# Docs: https://cursor.com/docs/cli/headless

FROM ubuntu:22.04

# Prevent interactive prompts
ENV DEBIAN_FRONTEND=noninteractive

# ---- 1. Base tools + essential utilities ----
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl ca-certificates \
    git ripgrep jq \
    python3.11 python3-pip \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# ---- 2. Node.js 20 (for Feishu integration + app.js) ----
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && \
    apt-get install -y --no-install-recommends nodejs && \
    apt-get clean && rm -rf /var/lib/apt/lists/* && \
    echo "✓ Node.js: $(node --version), npm: $(npm --version)"

# ---- 3. Python package management ----
RUN python3.11 -m pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir uv && \
    echo "✓ Python: $(python3.11 --version)"

# ---- 4. Optional: Enterprise registry configuration ----
# To use with internal npm/PyPI mirrors, copy these files before building:
#   docker build --build-arg COPY_CONFIGS=1 .
#
# Or set up configs after container creation:
#   docker cp ./config/npmrc container:/root/.npmrc
#   docker cp ./config/pip.conf container:/root/.pip/pip.conf
#
# For development/examples, see config/*.example files

# Copy example configs only (not the actual internal configs)
COPY config/*.example /tmp/
RUN mkdir -p /root/.pip /etc/pip \
    && echo "# Configure your npm registry in ~/.npmrc" > /root/.npmrc \
    && echo "[global]" > /root/.pip/pip.conf

# ---- 5. Cursor CLI installation (official) ----
RUN curl https://cursor.com/install -fsS | bash && \
    mkdir -p /opt/cursor-agent && \
    cp -r /root/.local/share/cursor-agent/* /opt/cursor-agent/ && \
    chmod -R 755 /opt/cursor-agent && \
    rm /usr/local/bin/agent 2>/dev/null || true && \
    ln -s /opt/cursor-agent/versions/*/cursor-agent /usr/local/bin/agent && \
    chmod +x /usr/local/bin/agent
ENV PATH="/usr/local/bin:${PATH}"

# ---- 6. Create non-root user for security ----
RUN groupadd -r cursor && useradd -r -g cursor -u 1000 -d /home/cursor -m cursor
RUN mkdir -p /home/cursor/.cursor /workspace /workspace/.logs && \
    chown -R cursor:cursor /home/cursor /workspace

# ---- 7. npm dependencies (Feishu integration) ----
WORKDIR /workspace
COPY package.json package-lock.json* ./
RUN npm ci --omit=dev 2>/dev/null || npm install --omit=dev

COPY --chown=cursor:cursor app.js ./

# ---- 8. Runtime environment ----
ENV DEBUG_FEISHU="" \
    LOG_LEVEL="info" \
    NODE_ENV="production"

EXPOSE 8080

# Run as non-root user
USER cursor

HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD agent --version > /dev/null 2>&1 || exit 1

ENTRYPOINT ["node"]
CMD ["app.js"]

