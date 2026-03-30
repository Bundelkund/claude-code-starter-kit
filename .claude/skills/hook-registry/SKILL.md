---
name: hook-registry
description: Detect unregistered hooks by comparing .claude/hooks/*.py with settings.local.json. Shows diff, optionally auto-registers. Use when "hook audit", "unregistered hooks", "hook status", or after adding new hooks.
---

# Hook Registry

> Detect and manage unregistered hooks in the project

## When to Use

**Use this skill when**:
- User says "hook audit", "hook status", "unregistered hooks"
- After creating new hook files
- During CTO audits (cto-architect-review)
- Debugging why a hook isn't firing

**NOT for**:
- Creating new hooks → Write the file directly
- Hook implementation details → Read the hook file

---

## Dynamic Context (vorgeladen)

### Hook Files on Disk
!`find .claude/hooks -name "*.py" -o -name "*.sh" 2>/dev/null | grep -v __pycache__ | grep -v .archive | sort`

### Registered Hooks in Settings
!`cat .claude/settings.local.json 2>/dev/null | grep -o '"python3 .claude/hooks/[^"]*\|"bash .claude/hooks/[^"]*' | sort || echo "No settings.local.json found"`

### Archived Hooks
!`ls .claude/hooks/.archive/ 2>/dev/null || echo "No archive directory"`

---

## Workflow

Hook-Dateien, registrierte Hooks und Archiv sind oben bereits vorgeladen. Direkt zum Vergleich:

### Step 1: Compare and Report

```
HOOK REGISTRY AUDIT
===================

Registered Hooks (3):
  PreToolUse:
    ✓ file_protector.py

  PostToolUse:
    ✓ auto_format.sh

  Non-blocking:
    ✓ worktree_guard.sh

Unregistered Hooks (0):
  (none)

STATUS: ✅ All hooks registered
```

### Step 4: Auto-Fix (Optional)

If unregistered hooks found:

```
User: "register missing hooks"

1. Determine hook type (PreToolUse/PostToolUse/Stop)
   - Validators → PostToolUse
   - Monitors → PostToolUse
   - Cleanup → Stop
   - Guards → PreToolUse

2. Generate settings.local.json patch
3. Show diff to user
4. Apply if approved
```

---

## Hook Categories

| Category | Event | Typical Matcher | Purpose |
|----------|-------|-----------------|---------|
| Guards | PreToolUse | `Edit\|Write` | Block dangerous operations |
| Validators | PostToolUse | `Edit\|Write` | Check output quality |
| Monitors | PostToolUse | `*` | Track metrics, log |
| Cleanup | Stop | `` | End-of-session tasks |

---

## Example Output

```
$ /hook-registry

HOOK REGISTRY AUDIT
================================

Hook Files Found: 3
Registered in settings.local.json: 3
Archived: 0

All hooks registered!

Breakdown by Event:
  PreToolUse:  1 hook (file_protector.py)
  PostToolUse: 1 hook (auto_format.sh)
  Non-blocking: 1 hook (worktree_guard.sh)
```

---

## Troubleshooting

### "Hook exists but doesn't fire"
1. Check settings.local.json registration
2. Verify matcher pattern covers the tool
3. Check hook syntax (must be valid Python/Bash)
4. Look for errors in hook output

### "Too many hooks slowing down"
1. Review PostToolUse hooks (run every operation)
2. Consider consolidating similar hooks
3. Archive unused hooks

---

## Related

- `cto-architect-review` - Includes hook audit in architecture review
- `.claude/hooks/` - Hook implementation files
- `.claude/settings.local.json` - Hook registration

---

## Changelog

- 2026-03-30: Adapted for Claude Code Starter Kit (3 default hooks)
