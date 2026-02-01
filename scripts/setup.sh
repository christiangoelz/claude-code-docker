#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# Parse arguments
WITH_OLLAMA=false
while [[ $# -gt 0 ]]; do
    case $1 in
        --with-ollama)
            WITH_OLLAMA=true
            shift
            ;;
        --help)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Build and set up the Claude Code Docker environment."
            echo ""
            echo "Options:"
            echo "  --with-ollama    Also set up Ollama for local model support"
            echo "  --help           Show this help message"
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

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
    echo "  Edit .env to add your ANTHROPIC_API_KEY and other settings."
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

# Ollama setup
if [ "$WITH_OLLAMA" = true ]; then
    echo ""
    echo "Setting up Ollama..."

    # Load .env for OLLAMA_MODEL setting
    if [ -f "$PROJECT_DIR/.env" ]; then
        set -a
        source "$PROJECT_DIR/.env"
        set +a
    fi
    OLLAMA_MODEL="${OLLAMA_MODEL:-qwen3-coder}"

    if [ "$USE_COMPOSE" = true ]; then
        echo "Starting Ollama service..."
        docker compose -f "$PROJECT_DIR/docker-compose.yml" --profile local up -d ollama

        echo "Waiting for Ollama to be ready..."
        for i in $(seq 1 30); do
            if docker exec ollama curl -sf http://localhost:11434/api/tags > /dev/null 2>&1; then
                break
            fi
            sleep 2
        done

        echo "Pulling model: $OLLAMA_MODEL (this may take a while)..."
        docker exec ollama ollama pull "$OLLAMA_MODEL"

        echo "Stopping Ollama service..."
        docker compose -f "$PROJECT_DIR/docker-compose.yml" --profile local stop ollama
    else
        echo "Docker Compose is required for Ollama setup."
        echo "Please install Docker Compose or pull the model manually."
    fi
fi

echo ""
echo "Setup complete!"
echo ""
echo "Next steps:"
echo "  1. Edit .env to set your ANTHROPIC_API_KEY"
echo ""
if [ "$USE_COMPOSE" = true ]; then
    echo "  Using Anthropic API:"
    echo "    docker compose up -d"
    echo "    docker compose exec claude-code claude"
    echo ""
    if [ "$WITH_OLLAMA" = true ]; then
        echo "  Using local models (Ollama):"
        echo "    docker compose --profile local up -d"
        echo "    docker compose exec claude-code claude --model $OLLAMA_MODEL"
    fi
else
    echo "  Run: ./scripts/run.sh"
    echo "  Or:  ./scripts/run.sh --local --model qwen3-coder"
fi
echo ""
echo "See README.md for more information."
