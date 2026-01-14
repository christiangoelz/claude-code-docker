# Claude Code Docker - Isolated Development Environment

[![Docker](https://img.shields.io/badge/Docker-20.10+-blue.svg)](https://www.docker.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Ubuntu](https://img.shields.io/badge/Ubuntu-24.04-orange.svg)](https://ubuntu.com/)
[![Security](https://img.shields.io/badge/Security-Isolation%20First-green.svg)](docs/SECURITY.md)

A secure, containerized setup for running [Claude Code](https://claude.ai/code) with complete isolation from your host system. Perfect for AI-assisted development while maintaining strong security boundaries.

## 🎯 Why This Matters

Running AI coding agents with full permissions on your host system poses risks:
- Accidental access to sensitive files (SSH keys, credentials, personal data)
- Unintended system modifications
- Lack of reproducible development environments

This Docker setup provides:
- ✅ **Complete file system isolation** - Agent only sees mounted directories
- ✅ **No host access** - SSH keys, home directory, and system files are protected
- ✅ **Easy reset** - Destroy and rebuild anytime without affecting your system
- ✅ **Reproducible environment** - Same setup across different machines
- ✅ **Resource limits** - Control CPU and memory usage
- ✅ **Non-root execution** - Runs as unprivileged user inside container

## 🚀 Quick Start

### Prerequisites
- Docker Engine 20.10+
- Docker Compose 2.0+ (optional, for compose setup)
- Active Claude subscription (Pro, Max, or API access)

### Method 1: Docker Compose (Recommended)
```bash
# Clone the repository
git clone https://github.com/yourusername/claude-code-docker.git
cd claude-code-docker

# Create workspace directory
mkdir -p workspace

# Build and run
docker compose up -d
docker compose exec claude-code bash

# Inside container: Authenticate with Claude
claude

# Follow the authentication prompts
```

### Method 2: Using Scripts
```bash
# Setup (builds the image)
./scripts/setup.sh

# Run Claude Code
./scripts/run.sh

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
  claude-code-isolated bash

# Inside container
claude
```

## 📁 Project Structure
```
claude-code-docker/
├── Dockerfile              # Main container definition
├── docker-compose.yml      # Compose orchestration
├── workspace/              # Your project files (mounted into container)
├── examples/               # Example projects
├── scripts/
│   ├── setup.sh           # Build and setup
│   ├── run.sh             # Run container
│   └── cleanup.sh         # Cleanup resources
└── docs/
    ├── SECURITY.md        # Security considerations
    └── USAGE.md           # Advanced usage guide
```

## 🔒 Security Features

### Isolation Boundaries

The container has:
- **No access** to your `~/.ssh` directory
- **No access** to your home directory
- **No access** to system files outside `/workspace`
- Runs as **non-root user** (UID 1001)
- Optional **network restrictions** (see docker-compose.yml)

### What Claude Code Can Access

- ✅ Files in the mounted `/workspace` directory
- ✅ Installed development tools (git, python, node)
- ✅ Internet for API calls and package downloads
- ❌ Your SSH keys
- ❌ Your credentials stored elsewhere on system
- ❌ Other projects outside `/workspace`

### Resource Limits

Default limits (configurable in `docker-compose.yml`):
- CPU: 2 cores max, 1 core reserved
- Memory: 4GB max, 2GB reserved

## 📖 Usage Examples

### Basic Project Work
```bash
# Start container
docker compose up -d
docker compose exec claude-code bash

# Inside container, navigate to workspace
cd /workspace

# Start Claude Code
claude --dangerously-skip-permissions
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
  claude-code-isolated

# Project 2
cd ~/project2
docker run --rm -it \
  -v "$(pwd):/workspace" \
  -v claude-config-project2:/home/claude/.claude \
  claude-code-isolated
```

## 🛠️ Customization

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

To completely isolate network access (Claude API still works via mounted socket):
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

## 🧹 Cleanup
```bash
# Stop and remove container
docker compose down

# Remove images and volumes (complete cleanup)
docker compose down -v --rmi all

# Or use cleanup script
./scripts/cleanup.sh --full
```

## 🤝 Contributing

Contributions welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Submit a pull request

## 📄 License

MIT License - see [LICENSE](LICENSE) file for details.

## 🔗 Related Projects

- [Official Claude Code](https://claude.ai/code)
- [Claude Code Documentation](https://code.claude.com/docs)
- [Docker DevContainers](https://containers.dev/)

## 📚 Further Reading

- [SECURITY.md](docs/SECURITY.md) - Detailed security analysis
- [USAGE.md](docs/USAGE.md) - Advanced usage patterns
- [ARCHITECTURE.md](docs/ARCHITECTURE.md) - System architecture and trust model

## ⚠️ Disclaimer

This is an educational project demonstrating secure AI agent deployment. Review security settings for your specific use case. Not affiliated with Anthropic.

---

**Author**: CJ  
**Expertise**: Privacy-preserving ML, Confidential Computing, Secure Multi-Party Computation
