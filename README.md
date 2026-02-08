# Claude Code Docker - Isolated Development Environment

[![Docker](https://img.shields.io/badge/Docker-20.10+-blue.svg)](https://www.docker.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Ubuntu](https://img.shields.io/badge/Ubuntu-24.04-orange.svg)](https://ubuntu.com/)

Run [Claude Code](https://docs.anthropic.com/en/docs/claude-code) inside a Docker container so it can only touch your project files — not your SSH keys, not your home directory, not your system. Switch between providers (Anthropic, Ollama local, Ollama Cloud, OpenRouter, or anything else) with one command.

---

## Table of Contents

- [Why This Matters](#why-this-matters)
- [Quick Start (5 minutes)](#quick-start-5-minutes)
- [Choose Your Provider](#choose-your-provider)
  - [Anthropic (subscription or API key)](#1-anthropic-subscription-or-api-key)
  - [Ollama Local](#2-ollama-local)
  - [Ollama Cloud](#3-ollama-cloud)
  - [Other Providers (OpenRouter, Together AI, Groq, ...)](#4-other-providers-openrouter-together-ai-groq-)
- [Provider Switching](#provider-switching)
- [Configuration Reference](#configuration-reference)
- [Security](#security)
- [Tips & Recipes](#tips--recipes)
- [Cleanup](#cleanup)
- [Project Structure](#project-structure)

---

## Why This Matters

Running AI coding agents with full permissions on your host system poses risks:
- Accidental access to sensitive files (SSH keys, credentials, personal data)
- Unintended system modifications
- Lack of reproducible development environments

This Docker setup provides:
- **File system isolation** — agent only sees the mounted workspace directory
- **No host file access** — SSH keys, home directory, and system files are protected
- **Easy reset** — destroy and rebuild anytime without affecting your system
- **Reproducible environment** — same setup across different machines
- **Non-root execution** — runs as unprivileged user inside container
- **Provider switching** — switch between Anthropic, Ollama, and any OpenAI-compatible API on the fly

---

## Quick Start (5 minutes)

### Prerequisites

- Docker Engine 20.10+ and Docker Compose 2.0+
- At least **one** of: Anthropic subscription, Anthropic API key, Ollama, or another provider

### Step 1: Clone and build

```bash
git clone https://github.com/christiangoelz/claude-code-docker.git
cd claude-code-docker
./scripts/setup.sh
```

This creates a `.env` file and builds the Docker image.

### Step 2: Start the container

```bash
docker compose up -d
```

### Step 3: Enter the container

```bash
docker compose exec claude-code bash
```

You'll see a welcome screen listing available commands. Now pick a provider below.

---

## Choose Your Provider

### 1. Anthropic (subscription or API key)

**Option A — Subscription (Claude Pro/Max):**

No API key needed. Log in once inside the container:

```bash
# Inside the container:
claude login                # Opens a browser link — follow the instructions
claude                      # Start coding!
```

Your login persists in a Docker volume, so you only do this once.

**Option B — API key:**

```bash
# On the host, before starting:
nano .env
# Add this line:   ANTHROPIC_API_KEY=sk-ant-your-key-here
# Save and exit

# Restart the container to pick up the change
docker compose down && docker compose up -d
docker compose exec claude-code claude
```

Or skip `.env` and pass it directly:
```bash
./scripts/run.sh --provider anthropic --api-key sk-ant-your-key-here
```

---

### 2. Ollama Local

Run models on your own machine. No internet needed once the model is downloaded.

**Step 1:** Install and start [Ollama](https://ollama.com/) on your **host machine** (not inside the container).

**Step 2:** Pull a model:
```bash
# On the host:
ollama pull qwen3-coder
```

**Step 3:** Inside the container, switch to Ollama:
```bash
# Inside the container:
use-ollama                          # Switches to local Ollama
claude --model qwen3-coder          # Start coding!
```

Or do it all in one command from the host:
```bash
./scripts/run.sh --provider ollama --model qwen3-coder
```

**Custom port:** Ollama defaults to port `11434`. If yours runs on a different port, set it in `.env`:

```bash
# In .env:
OLLAMA_PORT=8080
```

This is picked up by both `use-ollama` (inside the container) and `./scripts/run.sh --provider ollama` (from the host).

**Remote Ollama via SSH tunnel:**

If Ollama runs on a remote server, forward the port to your host first:
```bash
# On the host — keep this running in a separate terminal:
ssh -L 11434:localhost:11434 your-remote-server

# Then start the container normally:
./scripts/run.sh --provider ollama --model qwen3-coder
```

If the remote Ollama uses a non-default port (e.g. `8080`), match it on both sides:
```bash
# Forward remote port 8080 to local port 8080:
ssh -L 8080:localhost:8080 your-remote-server
```

```bash
# In .env:
OLLAMA_PORT=8080
```

---

### 3. Ollama Cloud

Run models on [Ollama's cloud GPUs](https://ollama.com/cloud) — no local GPU needed.

**Step 1:** Go to **https://ollama.com/settings/keys** and create an API key.

**Step 2 (option A) — Save the key in `.env` (recommended, only do this once):**

```bash
# On the host:
nano .env
# Add this line:   OLLAMA_API_KEY=your-ollama-cloud-key-here
# Save and exit
```

Then from the host:
```bash
./scripts/run.sh --provider ollama-cloud --model qwen3-coder
```

Or interactively inside the container:
```bash
docker compose exec claude-code bash

# Inside the container:
use-ollama-cloud              # Picks up OLLAMA_API_KEY from .env automatically
claude --model qwen3-coder
```

**Step 2 (option B) — Pass the key directly (no `.env` needed):**

```bash
# Inside the container:
use-ollama-cloud your-ollama-cloud-key-here
claude --model qwen3-coder
```

Or from the host:
```bash
./scripts/run.sh --provider ollama-cloud --auth-token your-ollama-cloud-key-here --model qwen3-coder
```

---

### 4. Other Providers (OpenRouter, Together AI, Groq, ...)

Any service with an OpenAI-compatible API works. You just need two things: **the base URL** and **your auth token**.

**Inside the container:**

```bash
# OpenRouter
use-provider https://openrouter.ai/api/v1 sk-or-your-key OpenRouter
claude --model anthropic/claude-sonnet-4

# Together AI
use-provider https://api.together.xyz/v1 your-together-key Together
claude --model meta-llama/Llama-3-70b

# Groq
use-provider https://api.groq.com/openai/v1 gsk_your-key Groq
claude --model llama-3.3-70b-versatile
```

**From the host (one-liner):**

```bash
./scripts/run.sh \
  --base-url https://openrouter.ai/api/v1 \
  --auth-token sk-or-your-key \
  --model anthropic/claude-sonnet-4
```

**Pre-configure in `.env` (always starts with this provider):**

```bash
# In .env:
ANTHROPIC_BASE_URL=https://openrouter.ai/api/v1
ANTHROPIC_AUTH_TOKEN=sk-or-your-key
```

---

## Provider Switching

You can switch providers at any time inside a running container — no restart needed.

| Command | What it does |
|---|---|
| `use-anthropic` | Switch to Anthropic API (restores saved API key, or subscription mode) |
| `use-ollama` | Switch to local Ollama on host machine |
| `use-ollama-cloud [KEY]` | Switch to Ollama Cloud — pass key or use `OLLAMA_API_KEY` from `.env` |
| `use-provider <url> <token> [name]` | Switch to any OpenAI-compatible API |
| `which-provider` | Show which provider is currently active |

After switching, run `claude` (Anthropic) or `claude --model <name>` (all other providers).

---

## Configuration Reference

All settings go in `.env`. Run `./scripts/setup.sh` to create it, or `cp .env.example .env`.

### Environment Variables

| Variable | What it does | Default |
|---|---|---|
| `ANTHROPIC_API_KEY` | Anthropic API key | _(not needed for subscription)_ |
| `ANTHROPIC_MODEL` | Default model (opus, sonnet, haiku) | `sonnet` |
| `ANTHROPIC_BASE_URL` | Custom API endpoint URL | _(unset = Anthropic)_ |
| `ANTHROPIC_AUTH_TOKEN` | Auth token for custom endpoint | _(unset)_ |
| `OLLAMA_API_KEY` | Ollama Cloud API key | _(unset)_ |
| `OLLAMA_HOST` | Local Ollama hostname | `localhost` |
| `OLLAMA_PORT` | Local Ollama port | `11434` |
| `WORKSPACE_PATH` | Host path mounted as `/workspace` | `./workspace` |

### Script Flags (run.sh)

| Flag | What it does |
|---|---|
| `--provider anthropic` | Start directly with Anthropic |
| `--provider ollama` | Start directly with local Ollama |
| `--provider ollama-cloud` | Start directly with Ollama Cloud |
| `--base-url URL` | Use any custom API endpoint |
| `--auth-token TOKEN` | Auth token for `--base-url` or `--provider ollama-cloud` |
| `--model NAME` | Model to use |
| `--api-key KEY` | Anthropic API key |
| `--skip-permissions` | Add `--dangerously-skip-permissions` (safe in container) |
| `--workspace PATH` | Mount a different directory as `/workspace` |
| _(no flags)_ | Interactive shell — switch providers inside |

---

## Security

### What is isolated

- Your `~/.ssh`, home directory, and all host files outside `/workspace` are **not accessible**
- The container runs as a **non-root user** (UID 1001)
- **no-new-privileges** security option is enabled

### What is shared

- The container uses **`network_mode: host`** so it can reach localhost services (Ollama, SSH tunnels, etc.)
- This means the container shares the host's network stack
- Files in the mounted `/workspace` directory are read-write
- Installed tools: git, python3, node, npm, ripgrep, build-essential

### Restricting network access

To disable all network access (fully air-gapped):
```yaml
# In docker-compose.yml, replace "network_mode: host" with:
network_mode: "none"
```

Or for default Docker bridge networking (isolated from host localhost, but internet works):
```yaml
# Just remove the network_mode line entirely
```

### Why `--dangerously-skip-permissions` is safe here

```bash
docker compose exec claude-code claude --dangerously-skip-permissions
```

This flag lets Claude Code run without asking permission for every file operation. Normally risky, but safe here because:
1. The container can only see `/workspace` — your host is protected
2. Easy to reset: `docker compose down -v` wipes everything

---

## Tips & Recipes

### Use with VSCode DevContainers

1. Open this project in VSCode
2. Install the "Dev Containers" extension
3. Click "Reopen in Container"
4. Claude Code is pre-installed and ready

### Multiple isolated projects

Each project gets its own container and config:
```bash
# Project A
docker run --rm -it --network host \
  -v ~/project-a:/workspace \
  -v claude-config-a:/home/claude/.claude \
  claude-code-isolated

# Project B
docker run --rm -it --network host \
  -v ~/project-b:/workspace \
  -v claude-config-b:/home/claude/.claude \
  claude-code-isolated
```

### Adding development tools

Edit `Dockerfile`, add your packages, then rebuild:
```dockerfile
RUN apt-get update && apt-get install -y \
    your-package-here \
    && rm -rf /var/lib/apt/lists/*
```

```bash
docker compose build --no-cache
```

### MCP server configuration

Mount your MCP config as read-only:
```yaml
# In docker-compose.yml under volumes:
- ./mcp-servers.json:/home/claude/.claude/mcp-servers.json:ro
```

---

## Cleanup

```bash
# Stop the container (keeps image and config volume)
docker compose down

# Full cleanup — removes image, config volume, everything
./scripts/cleanup.sh --full

# Or manually:
docker compose down -v --rmi all
```

---

## Project Structure

```
claude-code-docker/
├── Dockerfile              # Container image definition
├── entrypoint.sh           # Container startup (welcome screen, drops into bash)
├── docker-compose.yml      # Compose orchestration
├── .env.example            # Configuration template — copy to .env
├── workspace/              # Your project files (mounted into container)
├── examples/               # Example projects
├── scripts/
│   ├── setup.sh            # First-time setup: creates .env, builds image
│   ├── run.sh              # Run container with flags (--provider, --model, etc.)
│   ├── provider.sh         # Provider helpers (use-anthropic, use-ollama, use-ollama-cloud, use-provider)
│   └── cleanup.sh          # Stop containers, optionally remove everything (--full)
└── .devcontainer/          # VSCode Dev Container support
```

---

## Related Projects

- [Claude Code Documentation](https://docs.anthropic.com/en/docs/claude-code)
- [Ollama](https://ollama.com/)
- [Ollama Cloud](https://ollama.com/cloud)
- [Docker DevContainers](https://containers.dev/)

## Disclaimer

This is an educational project demonstrating secure AI agent deployment. Review security settings for your specific use case.
