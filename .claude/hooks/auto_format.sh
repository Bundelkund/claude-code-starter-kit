#!/bin/bash
# Claude Code Hook: Auto-Format After Edit/Write
# PostToolUse hook. Formats code with appropriate formatters.
# Supported: TypeScript/JavaScript (Prettier), Python (Black), JSON (jq)

set -euo pipefail

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty')

if [ -z "$FILE_PATH" ]; then
  exit 0
fi

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

case "$FILE_PATH" in
  *.ts|*.tsx|*.js|*.jsx)
    if command_exists npx; then
      echo "Formatting TypeScript/JavaScript: $FILE_PATH" >&2
      npx prettier --write "$FILE_PATH" 2>/dev/null || true
    fi
    ;;
  *.py)
    if command_exists black; then
      echo "Formatting Python: $FILE_PATH" >&2
      black "$FILE_PATH" 2>/dev/null || true
    fi
    ;;
  *.json)
    if command_exists jq; then
      echo "Formatting JSON: $FILE_PATH" >&2
      TMP=$(mktemp)
      jq '.' "$FILE_PATH" > "$TMP" 2>/dev/null && mv "$TMP" "$FILE_PATH" || rm -f "$TMP"
    fi
    ;;
  *)
    exit 0
    ;;
esac

exit 0
