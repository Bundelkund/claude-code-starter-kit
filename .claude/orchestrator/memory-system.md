# Memory System

> How to persist context across Claude Code sessions.

## Architecture Overview

```
+-------------------------------------------------------------+
|                     MEMORY SYSTEM                           |
+-----------+-----------+-----------+                         |
|  Work/    | Learning/ |  State/   |                         |
|  (HOT)    |  (WARM)   | (REALTIME)|                         |
+-----------+-----------+-----------+                         |
      |           |           |                               |
+-----------+-----------+-----------+                         |
| Signals/  |  Pattern  | Archive/  |                         |
| (PATTERNS)|  Detection|  (COLD)   |                         |
+-----------+-----------+-----------+                         |
+-------------------------------------------------------------+
```

### HOT — Work Memory
Current session state. What you're working on right now.
- Session memory file (e.g., `session-memory.yaml`)
- Active task context

### WARM — Learning Memory
Patterns and insights from past work.
- Known issues (`known-issues.md`)
- Lessons learned from retrospectives
- Recurring problem patterns

### REALTIME — State Memory
Quick-access session tracking.
- Task progress
- Files modified
- Decisions made

### PATTERNS — Signal Detection
Automated pattern recognition across sessions.
- **Threshold**: 3 occurrences in 7 days triggers action
- Example: Same import error 3x → add validation hook

### COLD — Archive
Historical reference, rarely accessed.
- Past retrospective reports
- Resolved known issues

## Learning Categorization

| Phase | What to Capture |
|-------|----------------|
| OBSERVE | Search patterns, file discovery shortcuts |
| PLAN | Estimation errors, missed dependencies |
| BUILD | Implementation patterns, code idioms |
| VERIFY | Test failures, common edge cases |
| ALGORITHM | Process improvements, orchestration insights |

## Signal Analysis

| Pattern | Threshold | Automated Action |
|---------|-----------|-----------------|
| `import_error` | 3 in 7 days | Add import validation hook |
| `test_timeout` | 2 in 1 day | Increase timeout config |
| `parallel_race_condition` | 1 occurrence | Force sequential for shared files |

## Practical Setup

1. **Minimum viable**: Use Claude Code's built-in `MEMORY.md` auto-memory
2. **Recommended**: Add `session-memory.yaml` for task tracking
3. **Advanced**: Add `known-issues.md` fed by review skills
