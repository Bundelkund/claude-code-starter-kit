#!/usr/bin/env python3
"""
Claude Code Hook: File Protection
==================================
PreToolUse hook for Edit and Write tools.
Prevents accidental editing of sensitive files.

Exit codes:
  0 = allow
  2 = block
"""

import json
import re
import sys
from pathlib import Path

# Protected file patterns (regex) — BLOCKED
PROTECTED_PATTERNS = [
    (r"\.env$", "Environment file"),
    (r"\.env\..*$", "Environment file"),
    (r"\.env\.local$", "Local environment file"),
    (r"\.env\.production$", "Production environment file"),
    (r"credentials\.json$", "Credentials file"),
    (r"secrets\.json$", "Secrets file"),
    (r"secrets/.*", "Secrets directory"),
    (r"\.ssh/.*", "SSH keys"),
    (r"\.aws/credentials$", "AWS credentials"),
    (r"\.gcp/.*\.json$", "GCP credentials"),
    (r"\.git/config$", "Git configuration"),
    (r".*\.backup-.*", "Backup file"),
]

# Files requiring explicit approval — WARNING only
SENSITIVE_PATTERNS = [
    (r"\.mcp\.json$", "MCP configuration (ensure secrets are in .env)"),
    (r"settings\.json$", "Settings file"),
    (r"settings\.local\.json$", "Local settings"),
    (r"package\.json$", "Package manifest"),
    (r"docker-compose\.yml$", "Docker Compose configuration"),
]


def _check_file_protection(file_path: str) -> tuple[bool, str]:
    normalized_path = Path(file_path).as_posix()

    for pattern, description in PROTECTED_PATTERNS:
        if re.search(pattern, normalized_path):
            return True, f"BLOCKED: Cannot modify {description}: {file_path}"

    for pattern, description in SENSITIVE_PATTERNS:
        if re.search(pattern, normalized_path):
            return False, f"WARNING: Modifying {description}: {file_path}"

    return False, ""


def main():
    try:
        input_data = json.load(sys.stdin)
    except json.JSONDecodeError as e:
        print(f"Error: Invalid JSON input: {e}", file=sys.stderr)
        sys.exit(1)

    tool_name = input_data.get("tool_name", "")
    if tool_name not in ["Edit", "Write"]:
        sys.exit(0)

    tool_input = input_data.get("tool_input", {})
    file_path = tool_input.get("file_path", "")

    if not file_path:
        sys.exit(0)

    is_protected, message = _check_file_protection(file_path)

    if message:
        print(message, file=sys.stderr)

    if is_protected:
        sys.exit(2)
    else:
        sys.exit(0)


if __name__ == "__main__":
    main()
