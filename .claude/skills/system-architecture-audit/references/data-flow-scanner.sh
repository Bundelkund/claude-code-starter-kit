#!/usr/bin/env bash
# data-flow-scanner.sh — Detect Supabase table read/write patterns in application code
#
# Usage:
#   ./data-flow-scanner.sh <repo-path> [--json] [--cross-repo <path2> <path3> ...]
#
# Output: Per-table mapping of read/write sources (files + operations)
# Dependencies: ripgrep (rg), jq (optional, for --json)
#
# Origin: WonderApply Dual-Profile-Bug (2026-03-27)
#   Letter Forge wrote to wa_profile_sections, Ranking read from profiles.
#   This script would have flagged: "profiles has readers but no writers in this repo"

set -euo pipefail

# --- Config ---
REPO_PATH="${1:-.}"
SHIFT_COUNT=1
JSON_MODE=false
CROSS_REPOS=()

# Parse flags
shift || true
while [[ $# -gt 0 ]]; do
  case "$1" in
    --json) JSON_MODE=true; shift ;;
    --cross-repo)
      shift
      while [[ $# -gt 0 && ! "$1" =~ ^-- ]]; do
        CROSS_REPOS+=("$1")
        shift
      done
      ;;
    *) shift ;;
  esac
done

# --- Patterns ---
# Python (supabase-py): .table("name") or .from_("name") followed by .select/.insert/.update/.upsert/.delete
PY_PATTERN='\.(?:table|from_?)\(["\x27](\w+)["\x27]\)\.(\w+)'
# TypeScript/JS (supabase-js): .from("name") followed by .select/.insert/.update/.upsert/.delete
TS_PATTERN='\.from\(["\x27`](\w+)["\x27`]\)\.(\w+)'
# SQL in migrations: CREATE TABLE, INSERT INTO, SELECT FROM, UPDATE, DELETE FROM
SQL_PATTERN='(?:CREATE TABLE|INSERT INTO|UPDATE|DELETE FROM|SELECT.*FROM)\s+(?:public\.)?(\w+)'

# --- Classification ---
classify_op() {
  local op="$1"
  case "$op" in
    select|eq|neq|gt|gte|lt|lte|like|ilike|is_|in_|contains|order|limit|range|single|maybeSingle|csv|count)
      echo "READ" ;;
    insert|upsert)
      echo "WRITE" ;;
    update)
      echo "WRITE" ;;
    delete)
      echo "WRITE" ;;
    *)
      echo "READ" ;;  # Default to READ for unknown chained methods
  esac
}

# --- Scan a single repo ---
scan_repo() {
  local repo="$1"
  local repo_name
  repo_name=$(basename "$repo")

  echo "# === $repo_name ($repo) ==="
  echo ""

  # Collect all matches: file:line:table:operation
  declare -A table_writers
  declare -A table_readers
  declare -A table_files

  # Scan Python files
  if compgen -G "$repo/**/*.py" > /dev/null 2>&1; then
    while IFS= read -r line; do
      local file op table category
      file=$(echo "$line" | cut -d: -f1)
      # Extract table and op from the match
      table=$(echo "$line" | grep -oP '\.(?:table|from_?)\(["\x27]\K\w+' | head -1)
      op=$(echo "$line" | grep -oP '\)\.\K\w+' | head -1)
      if [[ -n "$table" && -n "$op" ]]; then
        category=$(classify_op "$op")
        rel_file="${file#$repo/}"
        if [[ "$category" == "WRITE" ]]; then
          table_writers[$table]+="$rel_file($op) "
        else
          table_readers[$table]+="$rel_file($op) "
        fi
        table_files[$table]=1
      fi
    done < <(rg "$PY_PATTERN" "$repo" --type py --pcre2 -n 2>/dev/null || true)
  fi

  # Scan TypeScript/JavaScript files
  if compgen -G "$repo/**/*.ts" > /dev/null 2>&1 || compgen -G "$repo/**/*.tsx" > /dev/null 2>&1; then
    while IFS= read -r line; do
      local file op table category
      file=$(echo "$line" | cut -d: -f1)
      table=$(echo "$line" | grep -oP '\.from\(["\x27`]\K\w+' | head -1)
      op=$(echo "$line" | grep -oP '\)\.\K\w+' | head -1)
      if [[ -n "$table" && -n "$op" ]]; then
        category=$(classify_op "$op")
        rel_file="${file#$repo/}"
        if [[ "$category" == "WRITE" ]]; then
          table_writers[$table]+="$rel_file($op) "
        else
          table_readers[$table]+="$rel_file($op) "
        fi
        table_files[$table]=1
      fi
    done < <(rg "$TS_PATTERN" "$repo" --type ts --type tsx --pcre2 -n 2>/dev/null || \
             rg "$TS_PATTERN" "$repo" --glob '*.{ts,tsx,js,jsx}' --pcre2 -n 2>/dev/null || true)
  fi

  # --- Output ---
  echo "| Table | Writers | Readers | Warning |"
  echo "|-------|---------|---------|---------|"

  for table in $(echo "${!table_files[@]}" | tr ' ' '\n' | sort); do
    local writers="${table_writers[$table]:-NONE}"
    local readers="${table_readers[$table]:-NONE}"
    local warning=""

    # Detect anomalies
    if [[ "$writers" == "NONE" && "$readers" != "NONE" ]]; then
      warning="READ-ONLY in this repo (external writer?)"
    elif [[ "$writers" != "NONE" && "$readers" == "NONE" ]]; then
      warning="WRITE-ONLY (no consumer in this repo)"
    fi

    # Truncate long file lists
    writers=$(echo "$writers" | tr ' ' '\n' | head -3 | tr '\n' ', ' | sed 's/,$//')
    readers=$(echo "$readers" | tr ' ' '\n' | head -3 | tr '\n' ', ' | sed 's/,$//')

    echo "| $table | $writers | $readers | $warning |"
  done

  echo ""
}

# --- Main ---
echo "# Data Flow Scan"
echo "# Generated: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo ""

scan_repo "$REPO_PATH"

for extra in "${CROSS_REPOS[@]}"; do
  scan_repo "$extra"
done

# --- Cross-repo analysis ---
if [[ ${#CROSS_REPOS[@]} -gt 0 ]]; then
  echo ""
  echo "# === CROSS-REPO ANALYSIS ==="
  echo ""
  echo "Check manually: Tables that appear in multiple repos with different Writer/Reader roles"
  echo "may indicate a sync gap (like the WonderApply profiles vs wa_profile_sections bug)."
  echo ""
  echo "Key questions:"
  echo "  1. Does every table with readers also have writers in the same OR a connected repo?"
  echo "  2. Are there two tables serving the same purpose (semantic duplicates)?"
  echo "  3. If a table is written by repo A and read by repo B, is there a sync mechanism?"
fi
