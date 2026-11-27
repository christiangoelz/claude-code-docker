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
CONFIG_VOLUME="$HOME/claude-code-docker/data/claude"
IMAGE_NAME="claude-code-isolated"

# Parse arguments
SKIP_PERMISSIONS=false
GPU_ENABLED=false
PROVIDER=""
MODEL=""
API_KEY="${ANTHROPIC_API_KEY:-}"
BASE_URL=""
AUTH_TOKEN=""

usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Run Claude Code in an isolated Docker container."
    echo ""
    echo "Options:"
    echo "  --gpu                 Enable NVIDIA GPU support (requires nvidia-container-toolkit)"
    echo "  --skip-permissions    Run with --dangerously-skip-permissions (safe in container)"
    echo "  --workspace PATH      Path to workspace directory (default: ./workspace)"
    echo "  --provider PROVIDER   Start with provider: anthropic, ollama, or ollama-cloud (default: interactive)"
    echo "  --base-url URL        Custom OpenAI-compatible API endpoint (any provider)"
    echo "  --auth-token TOKEN    Auth token for the custom endpoint"
    echo "  --model MODEL         Model name to use (e.g., sonnet, qwen3-coder)"
    echo "  --api-key KEY         Anthropic API key (alternative to .env or env var)"
    echo "  --help                Show this help message"
    echo ""
    echo "Inside the container you can switch providers at any time:"
    echo "  use-anthropic                              Switch to Anthropic API"
    echo "  use-ollama                                 Switch to local Ollama"
    echo "  use-ollama-cloud [KEY]                     Switch to Ollama Cloud"
    echo "  use-provider <url> <token> [name]          Switch to any OpenAI-compatible API"
    echo "  which-provider                             Show current provider"
    echo ""
    echo "Examples:"
    echo "  $0                                                          # Interactive shell"
    echo "  $0 --provider anthropic                                     # Anthropic API"
    echo "  $0 --provider ollama --model qwen3-coder                    # Local Ollama"
    echo "  $0 --provider ollama-cloud --model qwen3-coder              # Ollama Cloud"
    echo "  $0 --base-url https://openrouter.ai/api/v1 --auth-token sk-or-xxx --model gpt-4o"
    echo "  $0 --skip-permissions --api-key sk-ant-...                  # API key, no prompts"
}

while [[ $# -gt 0 ]]; do
    case $1 in
        --gpu)
            GPU_ENABLED=true
            shift
            ;;
        --skip-permissions)
            SKIP_PERMISSIONS=true
            shift
            ;;
        --workspace)
            WORKSPACE="$2"
            shift 2
            ;;
        --provider)
            PROVIDER="$2"
            shift 2
            ;;
        --base-url)
            BASE_URL="$2"
            shift 2
            ;;
        --auth-token)
            AUTH_TOKEN="$2"
            shift 2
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

# Build environment flags — always pass both API key and host access
ENV_FLAGS="-e CLAUDE_CONFIG_DIR=/home/claude/.claude"

# Pass API key if available (provider.sh saves it for switching)
[ -n "$API_KEY" ] && ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_API_KEY=$API_KEY"
[ -n "$ANTHROPIC_MODEL" ] && ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_MODEL=$ANTHROPIC_MODEL"
# Pass Ollama API key so use-ollama-cloud works inside the container
[ -n "$OLLAMA_API_KEY" ] && ENV_FLAGS="$ENV_FLAGS -e OLLAMA_API_KEY=$OLLAMA_API_KEY"

# If --base-url was given, it takes priority over --provider
if [ -n "$BASE_URL" ]; then
    if [ -z "$AUTH_TOKEN" ]; then
        echo "Error: --base-url requires --auth-token"
        exit 1
    fi
    ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_BASE_URL=$BASE_URL"
    ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_AUTH_TOKEN=$AUTH_TOKEN"
    ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_API_KEY="
    ENV_FLAGS="$ENV_FLAGS -e CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1"
    [ -n "$API_KEY" ] && ENV_FLAGS="$ENV_FLAGS -e _SAVED_ANTHROPIC_API_KEY=$API_KEY"
    PROVIDER="custom"
else
    # Named provider shortcuts
    case "$PROVIDER" in
        ollama)
            ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_BASE_URL=http://localhost:${OLLAMA_PORT:-39131}"
            ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_AUTH_TOKEN=ollama"
            ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_API_KEY="
            ENV_FLAGS="$ENV_FLAGS -e CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1"
            [ -n "$API_KEY" ] && ENV_FLAGS="$ENV_FLAGS -e _SAVED_ANTHROPIC_API_KEY=$API_KEY"
            ;;
        ollama-cloud)
            OLLAMA_CLOUD_KEY="${AUTH_TOKEN:-${OLLAMA_API_KEY:-}}"
            if [ -z "$OLLAMA_CLOUD_KEY" ]; then
                echo "Error: Ollama Cloud requires OLLAMA_API_KEY."
                echo ""
                echo "Set it in .env:    OLLAMA_API_KEY=your-key-here"
                echo "Or pass it:        --auth-token your-key-here"
                echo ""
                echo "Get a key at:      https://ollama.com/settings/keys"
                exit 1
            fi
            ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_BASE_URL=https://ollama.com"
            ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_AUTH_TOKEN=$OLLAMA_CLOUD_KEY"
            ENV_FLAGS="$ENV_FLAGS -e ANTHROPIC_API_KEY="
            ENV_FLAGS="$ENV_FLAGS -e CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1"
            [ -n "$API_KEY" ] && ENV_FLAGS="$ENV_FLAGS -e _SAVED_ANTHROPIC_API_KEY=$API_KEY"
            ;;
        anthropic|"")
            # Default: Anthropic env vars are already set above
            ;;
        *)
            echo "Unknown provider: $PROVIDER (use 'anthropic', 'ollama', 'ollama-cloud', or --base-url for custom)"
            exit 1
            ;;
    esac
fi

# Build Claude command (only used if provider is set — otherwise interactive shell)
CLAUDE_CMD=""
if [ -n "$PROVIDER" ]; then
    CLAUDE_CMD="claude"
    [ "$SKIP_PERMISSIONS" = true ] && CLAUDE_CMD="$CLAUDE_CMD --dangerously-skip-permissions"
    [ -n "$MODEL" ] && CLAUDE_CMD="$CLAUDE_CMD --model $MODEL"
fi

# Build GPU flags
GPU_FLAGS=""
if [ "$GPU_ENABLED" = true ]; then
    GPU_FLAGS="--gpus all"
fi

# Display startup info
echo "Starting Claude Code container..."
[ "$GPU_ENABLED" = true ] && echo "  GPU:       enabled"
echo "  Workspace: $WORKSPACE"
if [ -n "$BASE_URL" ]; then
    echo "  Provider:  $BASE_URL"
    [ -n "$MODEL" ] && echo "  Model:     $MODEL"
elif [ -n "$PROVIDER" ]; then
    echo "  Provider:  $PROVIDER"
    [ -n "$MODEL" ] && echo "  Model:     $MODEL"
else
    echo "  Mode:      Interactive (switch providers inside — see 'use-provider --help')"
fi

# Run container
if [ -n "$CLAUDE_CMD" ]; then
    docker run --rm -it \
        -v "$WORKSPACE:/workspace" \
        -v "$CONFIG_VOLUME:/home/claude/.claude" \
        --network host \
        --name claude-code-sandbox \
        $GPU_FLAGS \
        $ENV_FLAGS \
        "$IMAGE_NAME" \
        $CLAUDE_CMD
else
    docker run --rm -it \
        -v "$WORKSPACE:/workspace" \
        -v "$CONFIG_VOLUME:/home/claude/.claude" \
        --network host \
        --name claude-code-sandbox \
        $GPU_FLAGS \
        $ENV_FLAGS \
        "$IMAGE_NAME"
fi

echo "Container stopped."
