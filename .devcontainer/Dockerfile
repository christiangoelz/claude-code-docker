# Use the main Dockerfile as base
FROM ubuntu:24.04

LABEL description="VSCode DevContainer for Claude Code with security isolation"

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
    sudo \
    && rm -rf /var/lib/apt/lists/*

# Create non-root user
RUN useradd -m -s /bin/bash -u 1001 claude && \
    echo "claude ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/claude

# Switch to non-root user
USER claude
WORKDIR /workspace

# Install Claude Code
RUN curl -fsSL https://claude.ai/install.sh | bash

# Add Claude to PATH
ENV PATH="/home/claude/.local/bin:${PATH}"

# Create config directory
RUN mkdir -p /home/claude/.claude

# Set default shell
SHELL ["/bin/bash", "-c"]
