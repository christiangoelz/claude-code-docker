#!/bin/bash
# =============================================================================
# Provider switching helpers for Claude Code
# Sourced automatically in the container shell.
#
# Shortcuts:
#   use-anthropic                     Switch to Anthropic API / subscription
#   use-ollama                        Switch to local Ollama (localhost)
#   use-ollama-cloud [API_KEY]        Switch to Ollama Cloud (ollama.com)
#
# Generic:
#   use-provider <url> <token> [name] Switch to any OpenAI-compatible API
#
# Status:
#   which-provider                    Show active provider
# =============================================================================

# Save the original API key so we can restore it when switching back
if [ -n "$ANTHROPIC_API_KEY" ]; then
    export _SAVED_ANTHROPIC_API_KEY="$ANTHROPIC_API_KEY"
fi

# Track custom provider name for display
export _PROVIDER_NAME=""

# ---- Switch to Anthropic API ------------------------------------------------
use-anthropic() {
    unset ANTHROPIC_BASE_URL
    unset ANTHROPIC_AUTH_TOKEN
    unset CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC
    _PROVIDER_NAME=""

    if [ -n "$_SAVED_ANTHROPIC_API_KEY" ]; then
        export ANTHROPIC_API_KEY="$_SAVED_ANTHROPIC_API_KEY"
        echo "Switched to Anthropic API (key: ...${ANTHROPIC_API_KEY: -6})"
    else
        unset ANTHROPIC_API_KEY
        echo "Switched to Anthropic API (subscription mode — run 'claude login' if needed)"
    fi
    echo "Run:  claude"
}

# ---- Switch to local Ollama --------------------------------------------------
use-ollama() {
    local host="${OLLAMA_HOST:-localhost}"
    local port="${OLLAMA_PORT:-11434}"

    # Quick connectivity check
    if ! curl -sf --max-time 2 "http://${host}:${port}/api/tags" > /dev/null 2>&1; then
        echo "WARNING: Cannot reach Ollama at ${host}:${port}"
        echo ""
        echo "Make sure Ollama is running on your host, or forward a remote instance:"
        echo "  ssh -L ${port}:localhost:${port} <remote-host>"
        echo ""
    fi

    unset ANTHROPIC_API_KEY
    export ANTHROPIC_BASE_URL="http://${host}:${port}"
    export ANTHROPIC_AUTH_TOKEN="ollama"
    export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
    _PROVIDER_NAME="Ollama (local)"

    echo "Switched to Ollama at ${host}:${port}"
    echo "Run:  claude --model <model-name>"
}

# ---- Switch to Ollama Cloud --------------------------------------------------
use-ollama-cloud() {
    local key="${1:-$OLLAMA_API_KEY}"

    if [ -z "$key" ]; then
        echo "Usage: use-ollama-cloud <API_KEY>"
        echo ""
        echo "Or set OLLAMA_API_KEY in your .env file so you don't have to type it every time."
        echo ""
        echo "To get an API key:"
        echo "  1. Go to https://ollama.com/settings/keys"
        echo "  2. Create a new API key"
        echo "  3. Copy it and run:  use-ollama-cloud <your-key>"
        return 1
    fi

    unset ANTHROPIC_API_KEY
    export ANTHROPIC_BASE_URL="https://ollama.com"
    export ANTHROPIC_AUTH_TOKEN="$key"
    export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
    _PROVIDER_NAME="Ollama Cloud"

    echo "Switched to Ollama Cloud (https://ollama.com)"
    echo "Run:  claude --model <model-name>"
    echo ""
    echo "Tip: Cloud model tags often match local ones. Example:"
    echo "  claude --model qwen3-coder"
}

# ---- Switch to any OpenAI-compatible provider --------------------------------
use-provider() {
    local url="$1"
    local token="$2"
    local name="$3"

    if [ -z "$url" ] || [ -z "$token" ]; then
        echo "Usage: use-provider <base-url> <auth-token> [name]"
        echo ""
        echo "Connect to any OpenAI-compatible API endpoint."
        echo ""
        echo "Examples:"
        echo "  use-provider https://openrouter.ai/api/v1 sk-or-xxx OpenRouter"
        echo "  use-provider https://api.together.xyz/v1 xxx-token Together"
        echo "  use-provider https://api.groq.com/openai/v1 gsk_xxx Groq"
        return 1
    fi

    unset ANTHROPIC_API_KEY
    export ANTHROPIC_BASE_URL="$url"
    export ANTHROPIC_AUTH_TOKEN="$token"
    export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
    _PROVIDER_NAME="${name:-Custom}"

    echo "Switched to ${_PROVIDER_NAME} (${url})"
    echo "Run:  claude --model <model-name>"
}

# ---- Show current provider ---------------------------------------------------
which-provider() {
    if [ -n "$_PROVIDER_NAME" ] && [ "$_PROVIDER_NAME" != "" ]; then
        echo "Provider: ${_PROVIDER_NAME} (${ANTHROPIC_BASE_URL})"
    elif [ -n "$ANTHROPIC_BASE_URL" ]; then
        echo "Provider: Custom (${ANTHROPIC_BASE_URL})"
    elif [ -n "$ANTHROPIC_API_KEY" ]; then
        echo "Provider: Anthropic API (key: ...${ANTHROPIC_API_KEY: -6})"
    else
        echo "Provider: Anthropic (subscription mode)"
    fi
}
