#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# Load .env file if present
if [ -f "$PROJECT_DIR/.env" ]; then
    set -a
    source "$PROJECT_DIR/.env"
    set +a
fi

# Default values
WORKSPACE="${WORKSPACE_PATH:-$(pwd)/workspace}"
CONFIG_VOLUME="claude-config"
IMAGE_NAME="claude-code-isolated"

# Parse arguments
SKIP_PERMISSIONS=false
USE_LOCAL=false
MODEL=""
API_KEY="${ANTHROPIC_API_KEY:-}"

usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Run Claude Code in an isolated Docker container."
    echo ""
    echo "Options:"
    echo "  --skip-permissions    Run with --dangerously-skip-permissions (safe in container)"
    echo "  --workspace PATH      Path to workspace directory (default: ./workspace)"
    echo "  --local               Use local models via Ollama (host must be running Ollama)"
    echo "  --model MODEL         Model name to use (e.g., sonnet, qwen3-coder)"
    echo "  --api-key KEY         Anthropic API key (alternative to .env or env var)"
    echo "  --help                Show this help message"
    echo ""
    echo "Authentication modes:"
    echo "  Default (no flags)    Anthropic subscription — run 'claude login' in container"
    echo "  --api-key KEY         Anthropic API key (pay-per-use)"
    echo "  --local               Local models via Ollama"
    echo ""
    echo "Environment variables (can also be set in .env):"
    echo "  ANTHROPIC_API_KEY     API key for Anthropic (not needed for subscription)"
    echo "  ANTHROPIC_BASE_URL    Custom API endpoint"
    echo "  ANTHROPIC_MODEL       Default model"
    echo "  WORKSPACE_PATH        Workspace directory path"
    echo ""
    echo "Examples:"
    echo "  $0                                  # Run with Anthropic subscription (default)"
    echo "  $0 --api-key sk-ant-xxx             # Run with API key"
    echo "  $0 --skip-permissions               # Run without permission prompts"
    echo "  $0 --local --model qwen3-coder      # Run with local Ollama model"
}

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
        --local)
            USE_LOCAL=true
            shift
            ;;
        --model)
            MODEL="$2"
            shift 2
            ;;
        --api-key)
            API_KEY="$2"
            shift 2
            ;;
        --help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            usage
            exit 1
            ;;
    esac
done

# Ensure workspace exists
mkdir -p "$WORKSPACE"

# Check if image exists
if ! docker image inspect "$IMAGE_NAME" &> /dev/null; then
    echo "Image not found. Run ./scripts/setup.sh first."
    exit 1
fi

# Build Claude command
CLAUDE_CMD="claude"
if [ "$SKIP_PERMISSIONS" = true ]; then
    CLAUDE_CMD="claude --dangerously-skip-permissions"
fi
if [ -n "$MODEL" ]; then
    CLAUDE_CMD="$CLAUDE_CMD --model $MODEL"
fi

# Build environment flags
ENV_FLAGS=""

if [ "$USE_LOCAL" = true ]; then
    echo "Local model mode: connecting to Ollama on host..."
    ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_BASE_URL=http://host.docker.internal:11434"
    ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_AUTH_TOKEN=ollama"
    ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_API_KEY="
    ENV_FLAGS="$ENV_FLAGS -e CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1"
else
    # Pass through Anthropic env vars
    [ -n "$API_KEY" ] && ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_API_KEY=$API_KEY"
    [ -n "$ANTHROPIC_BASE_URL" ] && ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_BASE_URL=$ANTHROPIC_BASE_URL"
    [ -n "$ANTHROPIC_AUTH_TOKEN" ] && ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_AUTH_TOKEN=$ANTHROPIC_AUTH_TOKEN"
    [ -n "$ANTHROPIC_MODEL" ] && ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_MODEL=$ANTHROPIC_MODEL"
    [ -n "$CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC" ] && ENV_FLAGS="$ENV_FLAGS -e CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=$CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC"
fi

# Run container
echo "Starting Claude Code container..."
echo "  Workspace: $WORKSPACE"
if [ "$USE_LOCAL" = true ]; then
    echo "  Mode: Local (Ollama)"
elif [ -n "$API_KEY" ]; then
    echo "  Mode: API Key"
else
    echo "  Mode: Anthropic Subscription (run 'claude login' if not yet authenticated)"
fi
[ -n "$MODEL" ] && echo "  Model: $MODEL"

docker run --rm -it \
    -v "$WORKSPACE:/workspace" \
    -v "$CONFIG_VOLUME:/home/claude/.claude" \
    --add-host=host.docker.internal:host-gateway \
    --name claude-code-sandbox \
    $ENV_FLAGS \
    "$IMAGE_NAME" \
    $CLAUDE_CMD

echo "Container stopped."
