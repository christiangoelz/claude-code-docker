#!/bin/bash
set -e

echo "Setting up Claude Code Docker environment..."

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "Docker is not installed. Please install Docker first."
    exit 1
fi

# Check if Docker Compose is available
if ! command -v docker compose &> /dev/null; then
    echo " Docker Compose not found. Will use docker commands instead."
    USE_COMPOSE=false
else
    USE_COMPOSE=true
fi

# Create workspace directory if it doesn't exist
echo "Creating workspace directory..."
mkdir -p workspace

# Build the Docker image
echo "Building Docker image..."
if [ "$USE_COMPOSE" = true ]; then
    docker compose build
else
    docker build -t claude-code-isolated .
fi

echo "Setup complete!"
echo ""
echo "Next steps:"
if [ "$USE_COMPOSE" = true ]; then
    echo "  1. Run: docker compose up -d"
    echo "  2. Connect: docker compose exec claude-code bash"
else
    echo "  1. Run: ./scripts/run.sh"
fi
echo "  3. Inside container: claude"
echo ""
echo "See README.md for more information"
