#!/bin/bash
set -e

# Default values
WORKSPACE="${WORKSPACE:-$(pwd)/workspace}"
CONFIG_VOLUME="claude-config"
IMAGE_NAME="claude-code-isolated"

# Parse arguments
SKIP_PERMISSIONS=false
while [[ $# -gt 0 ]]; do
    case $1 in
        --skip-permissions)
            SKIP_PERMISSIONS=true
            shift
            ;;
        --workspace)
            WORKSPACE="$2"
            shift 2
            ;;
        *)
            echo "Unknown option: $1"
            echo "Usage: $0 [--skip-permissions] [--workspace /path/to/workspace]"
            exit 1
            ;;
    esac
done

echo "🚀 Starting Claude Code container..."
echo "   Workspace: $WORKSPACE"

# Ensure workspace exists
mkdir -p "$WORKSPACE"

# Check if image exists
if ! docker image inspect "$IMAGE_NAME" &> /dev/null; then
    echo "❌ Image not found. Run ./scripts/setup.sh first."
    exit 1
fi

# Run container
echo "🐳 Launching container..."
if [ "$SKIP_PERMISSIONS" = true ]; then
    CLAUDE_CMD="claude --dangerously-skip-permissions"
else
    CLAUDE_CMD="bash"
fi

docker run --rm -it \
    -v "$WORKSPACE:/workspace" \
    -v "$CONFIG_VOLUME:/home/claude/.claude" \
    --name claude-code-sandbox \
    "$IMAGE_NAME" \
    $CLAUDE_CMD

echo "👋 Container stopped"
