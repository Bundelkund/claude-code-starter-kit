#!/bin/bash
# Worktree Guard — Warns when working directly in main while worktrees exist
# Non-blocking: Only prints warning, does not prevent actions

CURRENT_BRANCH=$(git branch --show-current 2>/dev/null)

if [[ "$CURRENT_BRANCH" == "main" ]] && [[ -d ".worktrees" ]]; then
  echo "============================================"
  echo "WARNING: Working directly in main branch"
  echo "         while worktrees exist!"
  echo "============================================"
  echo ""
  echo "Active worktrees:"
  ls -la .worktrees/ 2>/dev/null | grep "^d" | grep -v "^\." | awk '{print "  - " $NF}'
  echo ""
  echo "Consider: cd .worktrees/[feature]/"
  echo "============================================"
fi
