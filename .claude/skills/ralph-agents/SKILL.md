---
name: ralph-agents
version: 3.0.0
description: Orchestrate feature implementation by delegating to developer-agents. Process PRD features with parallel execution.
triggers:
  - ralph agents
  - agent orchestration
  - parallel agents
  - spawn agents
  - feature pipeline
allowed-tools:
  - Read
  - Grep
  - Glob
  - Bash(git:*)
  - Task
  - TodoWrite
---

# Ralph Agents Skill

## Core Transformation

**OLD pattern:** Claude does everything in one session. Context grows, errors compound, one mistake can cascade.

**NEW pattern:** Claude orchestrates isolated agents. Each agent has fresh context, bounded scope, and a single responsibility.

**Token savings:** ~70% reduction by running features through isolated agents vs. single-session execution.

## Execution Protocol

### Phase 0: Setup

1. Read the PRD file (features list with acceptance criteria)
2. Validate structure — each feature requires:
   - `id`
   - `title`
   - `description`
   - `acceptance_criteria`
   - `files_to_modify`

### Phase 0.5: Worktree Decision (Automatic)

For moderate or complex features, create a git worktree for isolation before spawning agents.

**Worktree-incompatible scenarios** (do not use worktrees for):
- Database migrations
- External service integrations

### Phase 1: Slice Processing

**CRITICAL — File Collision Check Before Parallelization**

```python
def can_safely_parallelize(features) -> bool:
    all_files = []
    for feature in features:
        all_files.extend(feature.get('files_to_modify', []))
    if len(all_files) != len(set(all_files)):
        warn("RACE CONDITION RISK: Features share files!")
        return False
    return True
```

If features share files, they MUST run sequentially, not in parallel.

**Parallelization limits:**
- Max 3–4 concurrent agents (rate limit consideration)
- Use batches of 3 if the feature set is large

**Each agent receives:**
- Feature spec (id, title, description, acceptance criteria)
- Relevant existing code context
- Explicit success criteria

### Phase 2: QA Gate per Slice (Automatic)

A QA agent spawns automatically after each slice completes.

**Blind Validation:** The QA agent sees ONLY the output, not the worker agent's journey or intermediate steps.

**QA checks:**
- Acceptance criteria met
- No TypeScript errors (if applicable)
- Clean imports (no unused)
- Tests pass
- Runtime smoke test: `console.error` count MUST equal 0

### Phase 3: Completion

| Outcome | Condition |
|---|---|
| PHASE_COMPLETE | All features pass QA |
| PARTIAL_COMPLETE | Some features failed — retry options presented |

Max 2 retries per feature before escalating to the user.

## Configuration

```yaml
auto_confirm: true             # No user approval between slices
qa_after_slice: automatic      # QA agent spawns automatically
MAX_PARALLEL_AGENTS: 4
MAX_RETRIES_PER_FEATURE: 2
```

## Critical Lessons on File Ownership

| Scenario | Result |
|---|---|
| 4 agents editing 1 file | Guaranteed failure (merge conflicts, overwritten work) |
| 4 agents editing 4 different files | Clean parallel execution |
| 5+ parallel agents | Rate limits hit — use batches of 3 |

The single most important pre-flight check is the file collision check. Do not skip it.
