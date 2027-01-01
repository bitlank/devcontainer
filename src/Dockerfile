FROM debian:latest

ENV DEBIAN_FRONTEND=noninteractive

# System packages
RUN apt-get update && apt-get install -y \
    unzip curl git sudo ca-certificates gnupg lsb-release \
    python3 python3-pip python3-venv \
    ripgrep jq vim file \
    netcat-openbsd dnsutils iputils-ping iproute2 net-tools \
    openssh-client bash-completion \
    && rm -rf /var/lib/apt/lists/*

# Node.js 22
RUN curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key \
       | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg \
    && echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_22.x nodistro main" \
       > /etc/apt/sources.list.d/nodesource.list \
    && apt-get update && apt-get install -y nodejs \
    && rm -rf /var/lib/apt/lists/*

# Docker CLI
RUN install -m 0755 -d /etc/apt/keyrings \
    && curl -fsSL https://download.docker.com/linux/debian/gpg \
       | gpg --dearmor -o /etc/apt/keyrings/docker.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
       https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
       > /etc/apt/sources.list.d/docker.list \
    && apt-get update && apt-get install -y docker-ce-cli \
    && rm -rf /var/lib/apt/lists/*

# uv (Python package runner, like npx for Python)
COPY --from=ghcr.io/astral-sh/uv:latest /uv /usr/local/bin/uv
COPY --from=ghcr.io/astral-sh/uv:latest /uvx /usr/local/bin/uvx

# Claude Code + Codex + OpenCode + Pi
RUN npm install -g @anthropic-ai/claude-code@latest @openai/codex@latest @opencode/cli@latest \
    && npm cache clean --force
RUN npm install -g --ignore-scripts @earendil-works/pi-coding-agent@latest \
    && npm cache clean --force
COPY --chmod=755 codex-launcher.sh /usr/local/bin/codex
RUN claude --version && codex --version && opencode --version && pi --version

# Agent defaults (system policy under /etc — not covered by .dev/state mounts).
# Docker provides the sandbox boundary; Codex/Claude inner sandboxes are
# redundant here, so both run fully allowed. OpenCode already allows tools by
# default; /etc/opencode disables updates and allows .env reads. Cursor has no
# /etc path — entrypoint seeds ~/.cursor/cli-config.json if missing
# (bind-mounted from .dev/state).
COPY defaults/ /usr/share/devcontainer/defaults/
RUN mkdir -p /etc/codex /etc/claude-code /etc/opencode \
    && cp /usr/share/devcontainer/defaults/codex/config.toml /etc/codex/config.toml \
    && cp /usr/share/devcontainer/defaults/claude/managed-settings.json \
         /etc/claude-code/managed-settings.json \
    && cp /usr/share/devcontainer/defaults/opencode/opencode.json \
         /etc/opencode/opencode.json

# Lean dev user. Entrypoint remaps UID/GID to match the host.
RUN groupadd -g 1000 dev \
    && useradd -m -u 1000 -g 1000 -G sudo -s /bin/bash dev \
    && echo "dev ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

ENV DOCKER_CLI_HINTS=false
ENV AGENT_CLI_CREDENTIAL_STORE=file
ENV PI_SKIP_VERSION_CHECK=1
ENV PATH="/home/dev/.local/bin:${PATH}"

WORKDIR /workspace

# Cursor Agent CLI.
# Install outside /home/dev to avoid OverlayFS copy-up during UID/GID remapping.
# Preserve Cursor's expected installation path using a symlink.
# Keep application files root-owned and disable runtime automatic updates.
COPY --chmod=755 cursor-launcher.sh /usr/local/bin/agent
RUN set -eu; \
    install -d -o dev -g dev /usr/local/share/cursor-agent; \
    runuser -u dev -- mkdir -p /home/dev/.config /home/dev/.local/share; \
    runuser -u dev -- ln -s /usr/local/share/cursor-agent \
        /home/dev/.local/share/cursor-agent; \
    curl -fsSL https://cursor.com/install | runuser -u dev -- bash; \
    chown -R root:root /usr/local/share/cursor-agent; \
    chmod -R a+rX /usr/local/share/cursor-agent; \
    launcher="$(readlink -f /home/dev/.local/bin/agent)"; \
    case "$launcher" in \
        /usr/local/share/cursor-agent/*) ;; \
        *) echo "Unexpected Cursor launcher: $launcher" >&2; exit 1 ;; \
    esac; \
    ln -s "$launcher" /usr/local/share/cursor-agent/launcher; \
    ln -sf /usr/local/bin/agent /usr/local/bin/cursor-agent; \
    runuser -u dev -- ln -sf /usr/local/bin/agent /home/dev/.local/bin/agent; \
    runuser -u dev -- ln -sf /usr/local/bin/agent /home/dev/.local/bin/cursor-agent; \
    runuser -u dev -- /usr/local/bin/agent --version

# Bash config (history file bind-mounted by devcontainer.sh)
RUN { \
      echo '[ -f /etc/bash_completion ] && source /etc/bash_completion'; \
      echo 'export PATH="$HOME/.local/bin:$PATH"'; \
      echo 'HISTSIZE=10000'; \
      echo 'HISTFILESIZE=20000'; \
      echo 'shopt -s histappend'; \
    } > /home/dev/.bashrc \
    && chown dev:dev /home/dev/.bashrc

# Entrypoint runs as root, remaps dev, then execs the user command.
COPY dev-entrypoint.sh /usr/local/bin/dev-entrypoint.sh
RUN chmod +x /usr/local/bin/dev-entrypoint.sh

# Build-only; don't leave noninteractive apt in the runtime image.
ENV DEBIAN_FRONTEND=

ENTRYPOINT ["/usr/local/bin/dev-entrypoint.sh"]
CMD ["bash"]
