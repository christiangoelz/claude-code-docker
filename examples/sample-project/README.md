# Example: Python Data Analysis Project

This example demonstrates using Claude Code in Docker to work on a Python data analysis project with complete isolation.

## Setup
```bash
# From repo root
cd examples/sample-project

# Copy to workspace
cp -r . ../../workspace/data-analysis

# Start container
cd ../..
docker compose up -d
docker compose exec claude-code bash
```

## Inside Container
```bash
cd /workspace/data-analysis

# Let Claude Code help you
claude --dangerously-skip-permissions

# Example prompts to try:
# - "Create a Python script to analyze the sample CSV data"
# - "Add visualization with matplotlib"
# - "Write unit tests for the analysis functions"
```

## What's Safe Here?

Since this runs in Docker:
- Claude can freely read/write in `/workspace`
- Claude can install Python packages
- Your host system is protected
- Easy to reset if something goes wrong

## Files Included

- `data/sample.csv` - Sample dataset
- `requirements.txt` - Python dependencies
- `README.md` - This file
