FROM ubuntu:24.04

# Metadata
LABEL maintainer="christiangoelz"
LABEL description="Isolated Docker environment for Claude Code"
LABEL version="1.0"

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
RUN useradd -m -s /bin/bash -u 1001 claude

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

# Default command
CMD ["/bin/bash"]
