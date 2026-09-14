#!/bin/bash
# Hook: checks whether an architectural file was touched by Edit/Write,
# and reminds you to update the documentation.
#
# Runs as a PostToolUse hook for Edit and Write.
# Input: JSON with tool_input on stdin.

set -euo pipefail

# Read the input from stdin
INPUT=$(cat)

# Extract the file path from tool_input
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty' 2>/dev/null)

if [ -z "$FILE_PATH" ]; then
    exit 0
fi

# Architectural files whose change calls for a documentation update
# TUNE THIS FOR YOUR PROJECT
WATCH_PATTERNS=(
    "CLAUDE.md"
    "docker-compose"
    "database/migrations/"
    "app/Models/"
    ".env.demo"
    ".env.example"
    ".docs/"
)

MATCHED=false
for pattern in "${WATCH_PATTERNS[@]}"; do
    if [[ "$FILE_PATH" == *"$pattern"* ]]; then
        MATCHED=true
        break
    fi
done

if [ "$MATCHED" = true ]; then
    # Check that the file is not documentation itself (avoid recursion)
    if [[ "$FILE_PATH" == *".docs/wiki/"* ]]; then
        exit 0
    fi

    cat <<'EOF'
{"systemMessage":"📝 DOCS: An architectural file changed. Check that the documentation in .docs/ is still accurate."}
EOF
fi
