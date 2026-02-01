# Claude Code Docker - Isolated Development Environment

[![Docker](https://img.shields.io/badge/Docker-20.10+-blue.svg)](https://www.docker.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Ubuntu](https://img.shields.io/badge/Ubuntu-24.04-orange.svg)](https://ubuntu.com/)
[![Security](https://img.shields.io/badge/Security-Isolation%20First-green.svg)](docs/SECURITY.md)

A secure, containerized setup for running [Claude Code](https://claude.ai/code) with complete isolation from your host system. Supports three authentication methods: Anthropic subscription (default), API key, and local models via Ollama.

## Why This Matters

Running AI coding agents with full permissions on your host system poses risks:
- Accidental access to sensitive files (SSH keys, credentials, personal data)
- Unintended system modifications
- Lack of reproducible development environments

This Docker setup provides:
- **Complete file system isolation** - Agent only sees mounted directories
- **No host access** - SSH keys, home directory, and system files are protected
- **Easy reset** - Destroy and rebuild anytime without affecting your system
- **Reproducible environment** - Same setup across different machines
- **Resource limits** - Control CPU and memory usage
- **Non-root execution** - Runs as unprivileged user inside container
- **Local model support** - Use Ollama for fully offline AI-assisted development

## Quick Start

### Prerequisites
- Docker Engine 20.10+
- Docker Compose 2.0+ (optional, for compose setup)
- Anthropic subscription (Claude Pro/Max), API key, **or** Ollama for local models

### Authentication Methods

| Method | Setup | Best For |
|---|---|---|
| **Anthropic Subscription** (default) | Run `claude login` inside container | Claude Pro/Max subscribers, no API key needed |
| **API Key** | Set `ANTHROPIC_API_KEY` in `.env` | Pay-per-use via Anthropic API |
| **Local Models (Ollama)** | Run with `--local` flag | Fully offline, privacy-focused development |

### Method 1: Docker Compose (Recommended)
```bash
# Clone the repository
git clone https://github.com/yourusername/claude-code-docker.git
cd claude-code-docker

# Set up environment
./scripts/setup.sh

# Option A: Use Anthropic subscription (default, no API key needed)
docker compose up -d
docker compose exec claude-code claude login
docker compose exec claude-code claude

# Option B: Use API key — edit .env first
nano .env
docker compose up -d
docker compose exec claude-code claude
```

### Method 2: Using Scripts
```bash
# Setup (builds the image, creates .env)
./scripts/setup.sh

# Run Claude Code (uses subscription login by default)
./scripts/run.sh

# Or set API key in .env first for API mode
nano .env
./scripts/run.sh

# Run with local models
./scripts/run.sh --local --model qwen3-coder

# Clean up when done
./scripts/cleanup.sh
```

### Method 3: Manual Docker Run
```bash
# Build image
docker build -t claude-code-isolated .

# Run container
docker run --rm -it \
  -v "$(pwd)/workspace:/workspace" \
  -v claude-config:/home/claude/.claude \
  -e ANTHROPIC_API_KEY=your-key-here \
  claude-code-isolated claude
```

## Configuration

All settings are managed via a `.env` file. Run `./scripts/setup.sh` to create one from the template, or copy manually:

```bash
cp .env.example .env
```

### Key Variables

| Variable | Description | Default |
|---|---|---|
| `ANTHROPIC_API_KEY` | Your Anthropic API key | _(required for API mode, not needed for subscription)_ |
| `ANTHROPIC_MODEL` | Model to use (opus, sonnet, haiku) | `sonnet` |
| `ANTHROPIC_BASE_URL` | Custom API endpoint | Anthropic API |
| `WORKSPACE_PATH` | Host path to mount as workspace | `./workspace` |
| `CPU_LIMIT` | Max CPU cores for container | `2.0` |
| `MEMORY_LIMIT` | Max memory for container | `4G` |
| `OLLAMA_MODEL` | Default Ollama model to pull | `qwen3-coder` |

See `.env.example` for the full list with documentation.

## Using Local Models (Ollama)

Run Claude Code with local models for fully offline development.

### Option A: Docker Compose (Ollama in container)

```bash
# Setup with Ollama (pulls model automatically)
./scripts/setup.sh --with-ollama

# Configure .env for local mode
echo 'ANTHROPIC_BASE_URL=http://ollama:11434' >> .env
echo 'ANTHROPIC_AUTH_TOKEN=ollama' >> .env
echo 'ANTHROPIC_API_KEY=' >> .env

# Start both services
docker compose --profile local up -d

# Run Claude Code with a local model
docker compose exec claude-code claude --model qwen3-coder
```

### Option B: Script with host Ollama

If Ollama is already running on your host machine:

```bash
# Ensure Ollama is running and has a model
ollama pull qwen3-coder

# Run Claude Code pointing at host Ollama
./scripts/run.sh --local --model qwen3-coder
```

### Recommended Local Models

| Model | Size | Notes |
|---|---|---|
| `qwen3-coder` | ~16GB | Strong coding performance |
| `glm-4.7` | ~10GB | Good general purpose |
| `gpt-oss:20b` | ~12GB | Balanced size/quality |

Models require 64k+ token context window. Ensure your machine has sufficient RAM (16GB+ recommended, 32GB+ for larger models).

## Project Structure
```
claude-code-docker/
├── Dockerfile              # Main container definition
├── docker-compose.yml      # Compose orchestration (with Ollama profile)
├── .env.example            # Configuration template
├── workspace/              # Your project files (mounted into container)
├── examples/               # Example projects
├── scripts/
│   ├── setup.sh           # Build and setup (--with-ollama)
│   ├── run.sh             # Run container (--local, --model, --api-key)
│   └── cleanup.sh         # Cleanup resources
└── .devcontainer/          # VSCode Dev Container support
```

## Security Features

### Isolation Boundaries

The container has:
- **No access** to your `~/.ssh` directory
- **No access** to your home directory
- **No access** to system files outside `/workspace`
- Runs as **non-root user** (UID 1001)
- Optional **network restrictions** (see docker-compose.yml)
- **no-new-privileges** security option

### What Claude Code Can Access

- Files in the mounted `/workspace` directory
- Installed development tools (git, python, node)
- Internet for API calls and package downloads

### Resource Limits

Configurable in `.env` (defaults applied via docker-compose):
- CPU: 2 cores max
- Memory: 4GB max

## Usage Examples

### Basic Project Work
```bash
docker compose up -d
docker compose exec claude-code claude --dangerously-skip-permissions
```

The `--dangerously-skip-permissions` flag is safe here because:
1. Container is isolated from host system
2. Only `/workspace` is accessible
3. Easy to reset if something goes wrong

### Working with VSCode DevContainers

See `.devcontainer/` directory for VSCode integration:

1. Open project in VSCode
2. Install "Dev Containers" extension
3. Click "Reopen in Container"
4. Claude Code is pre-installed and ready to use

### Multiple Projects

Each project can have its own isolated container:
```bash
# Project 1
cd ~/project1
docker run --rm -it \
  -v "$(pwd):/workspace" \
  -v claude-config-project1:/home/claude/.claude \
  -e ANTHROPIC_API_KEY=$ANTHROPIC_API_KEY \
  claude-code-isolated claude

# Project 2
cd ~/project2
docker run --rm -it \
  -v "$(pwd):/workspace" \
  -v claude-config-project2:/home/claude/.claude \
  -e ANTHROPIC_API_KEY=$ANTHROPIC_API_KEY \
  claude-code-isolated claude
```

### Script Options

```bash
# See all options
./scripts/run.sh --help

# Run with specific API key
./scripts/run.sh --api-key sk-ant-xxx

# Run with local model and skip permissions
./scripts/run.sh --local --model qwen3-coder --skip-permissions

# Custom workspace
./scripts/run.sh --workspace ~/my-project
```

## Customization

### Adding Tools

Edit `Dockerfile` to add development tools:
```dockerfile
RUN apt-get update && apt-get install -y \
    rust \
    cargo \
    postgresql-client \
    && rm -rf /var/lib/apt/lists/*
```

Then rebuild:
```bash
docker compose build --no-cache
```

### Network Restrictions

To completely isolate network access:
```yaml
# In docker-compose.yml
services:
  claude-code:
    network_mode: "none"
```

### MCP Server Configuration

Mount your MCP server config:
```yaml
volumes:
  - ./mcp-servers.json:/home/claude/.claude/mcp-servers.json:ro
```

## Cleanup
```bash
# Stop and remove container
docker compose down

# Remove images and volumes (complete cleanup)
docker compose down -v --rmi all

# Or use cleanup script
./scripts/cleanup.sh --full
```

## Related Projects

- [Official Claude Code](https://claude.ai/code)
- [Claude Code Documentation](https://code.claude.com/docs)
- [Ollama](https://ollama.com/)
- [Docker DevContainers](https://containers.dev/)

## Disclaimer

This is an educational project demonstrating secure AI agent deployment. Review security settings for your specific use case.
