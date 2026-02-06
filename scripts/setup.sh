#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "Setting up Claude Code Docker environment..."

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "Error: Docker is not installed. Please install Docker first."
    exit 1
fi

# Check if Docker Compose is available
if ! command -v docker compose &> /dev/null; then
    echo "Note: Docker Compose not found. Will use docker commands instead."
    USE_COMPOSE=false
else
    USE_COMPOSE=true
fi

# Create .env from template if it doesn't exist
if [ ! -f "$PROJECT_DIR/.env" ]; then
    echo "Creating .env from template..."
    cp "$PROJECT_DIR/.env.example" "$PROJECT_DIR/.env"
    echo "  Edit .env to configure your API key and settings."
else
    echo "  .env file already exists, skipping."
fi

# Create workspace directory if it doesn't exist
echo "Creating workspace directory..."
mkdir -p "$PROJECT_DIR/workspace"

# Build the Docker image
echo "Building Docker image..."
if [ "$USE_COMPOSE" = true ]; then
    docker compose -f "$PROJECT_DIR/docker-compose.yml" build
else
    docker build -t claude-code-isolated "$PROJECT_DIR"
fi

echo ""
echo "Setup complete!"
echo ""
echo "Run the container:"
echo "  ./scripts/run.sh                                        # Interactive (switch providers inside)"
echo "  ./scripts/run.sh --provider anthropic                   # Anthropic API"
echo "  ./scripts/run.sh --provider ollama --model X            # Local Ollama"
echo "  ./scripts/run.sh --provider ollama-cloud --model X      # Ollama Cloud"
echo ""
echo "Inside the container you can switch providers at any time:"
echo "  use-anthropic                      Anthropic API / subscription"
echo "  use-ollama                         Local Ollama on host"
echo "  use-ollama-cloud [KEY]             Ollama Cloud (ollama.com)"
echo "  use-provider <url> <token> [name]  Any OpenAI-compatible API"
echo "  which-provider                     Show active provider"
echo ""
echo "See README.md for more information."
