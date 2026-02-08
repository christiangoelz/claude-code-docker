#!/bin/bash
# =============================================================================
# Claude Code Docker — Entrypoint
# =============================================================================

# Source provider-switching helpers
source /home/claude/provider.sh

# If the user passed a command (e.g. "claude"), run it directly
if [ $# -gt 0 ]; then
    exec "$@"
fi

# Interactive mode — show welcome and drop into bash
cat <<'WELCOME'
╔═══════════════════════════════════════════════════════════════════════╗
║                        Claude Code Docker                            ║
╠═══════════════════════════════════════════════════════════════════════╣
║                                                                      ║
║  Quick start — pick a provider:                                      ║
║                                                                      ║
║    use-anthropic                     Anthropic API / subscription     ║
║    use-ollama                        Local Ollama on host machine     ║
║    use-ollama-cloud [KEY]            Ollama Cloud (ollama.com)        ║
║    use-provider <url> <token> [name] Any OpenAI-compatible API       ║
║                                                                      ║
║  Then run:                                                           ║
║    claude                            (Anthropic)                     ║
║    claude --model <model-name>       (all other providers)           ║
║                                                                      ║
║  Status:                                                             ║
║    which-provider                    Show active provider             ║
║                                                                      ║
╚═══════════════════════════════════════════════════════════════════════╝
WELCOME

which-provider
echo ""

exec /bin/bash
