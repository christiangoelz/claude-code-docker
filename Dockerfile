FROM ubuntu:24.04

# Metadata
LABEL maintainer="christiangoelz"
LABEL description="Isolated Docker environment for Claude Code"
LABEL version="2.0"

# Install dependencies
RUN apt-get update && apt-get install -y \
    curl \
    git \
    python3 \
    python3-pip \
    python3-venv \
    nodejs \
    npm \
    ripgrep \
    build-essential \
    && rm -rf /var/lib/apt/lists/*

# Create non-root user for security
RUN userdel -r ubuntu 2>/dev/null || true \
    && useradd -m -s /bin/bash -u 1000 claude

# Add provider-switching helpers and entrypoint
COPY --chown=claude:claude scripts/provider.sh /home/claude/provider.sh
COPY --chown=claude:claude entrypoint.sh /home/claude/entrypoint.sh
RUN chmod +x /home/claude/entrypoint.sh /home/claude/provider.sh

# Source provider helpers in every bash session
RUN echo '\n# Claude Code provider helpers\nsource /home/claude/provider.sh\n' >> /home/claude/.bashrc

# Switch to non-root user
USER claude
WORKDIR /workspace

# Install Claude Code
RUN curl -fsSL https://claude.ai/install.sh | bash

# Add Claude to PATH
ENV PATH="/home/claude/.local/bin:${PATH}"

# Create directories for persistent config
RUN mkdir -p /home/claude/.claude

# Set working directory
WORKDIR /workspace

ENTRYPOINT ["/home/claude/entrypoint.sh"]
