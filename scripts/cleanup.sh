#!/bin/bash
set -e

# Parse arguments
FULL_CLEANUP=false
while [[ $# -gt 0 ]]; do
    case $1 in
        --full)
            FULL_CLEANUP=true
            shift
            ;;
        *)
            echo "Unknown option: $1"
            echo "Usage: $0 [--full]"
            echo "  --full: Remove images and volumes (complete cleanup)"
            exit 1
            ;;
    esac
done

echo "Cleaning up Claude Code Docker environment..."

# Stop running containers
echo "Stopping containers..."
if docker compose ps -q 2>/dev/null | grep -q .; then
    docker compose down
else
    docker stop claude-code-sandbox 2>/dev/null || true
fi

if [ "$FULL_CLEANUP" = true ]; then
    echo "Performing full cleanup (images and volumes)..."
    
    # Remove with docker compose if available
    if command -v docker compose &> /dev/null; then
        docker compose down -v --rmi all 2>/dev/null || true
    fi
    
    # Remove image
    docker rmi claude-code-isolated 2>/dev/null || true
    
    # Remove volumes
    docker volume rm claude-config 2>/dev/null || true
    
    echo "Full cleanup complete!"
    echo "   All images, containers, and volumes have been removed."
else
    echo "Cleanup complete!"
    echo "   Containers stopped. Images and volumes preserved."
    echo "   Run with --full flag to remove everything."
fi
