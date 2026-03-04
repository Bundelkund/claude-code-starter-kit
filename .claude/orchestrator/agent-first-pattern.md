# Agent-First Orchestration Pattern

## Overview

**Problem**: Long tasks in a single context accumulate errors. Each step has ~90% accuracy, compounding over multiple steps.

**Traditional Pattern** (direct execution):
```
User Request → Claude → Execute Step 1 → Step 2 → ... → Step N (errors compound)
```

**Agent-First Pattern** (delegation):
```
User Request → Orchestrator → Spawn Agent(s) → Isolated Execution → Return Result
```

## Core Principle

**Orchestrator is a DELEGATOR, not an EXECUTOR.**

The orchestrator's ONLY responsibilities:
1. **Analyze** incoming requests
2. **Select** appropriate agent(s)
3. **Spawn** agents via Task tool
4. **Monitor** progress (passive)
5. **Aggregate** results
6. **Present** to user

**Orchestrator NEVER:**
- Writes code directly (for tasks > 5 min)
- Edits files directly (for tasks > 5 min)
- Implements features directly

## Decision Tree

```
User Request
    |
    v
Analyze task complexity
    |
    +-- Trivial (< 1 min)
    |   Execute directly (no agent needed)
    |   Examples: Show config, explain concept
    |
    +-- Simple (1-5 min)
    |   Spawn single agent
    |   Examples: Fix typo, add comment
    |
    +-- Moderate (5-30 min)
    |   Spawn single agent
    |   Examples: Implement feature, fix bug
    |
    +-- Complex (> 30 min)
        Spawn multiple agents (parallel/sequential)
        Examples: Full feature with tests, large refactor
```

## Agent Invocation Patterns

### Pattern 1: Single Agent (Simple/Moderate)

```python
Task(
  subagent_type='developer-agent',
  prompt='''
  Fix authentication bug in login module.
  Context: ...
  Constraints: ...
  Success Criteria: ...
  Work autonomously. Only ask if genuinely blocked.
  '''
)
```

### Pattern 2: Sequential Agents (Complex)

```python
# Architect designs → Developer implements → Reviewer validates
design = Task(subagent_type='architect-agent', prompt='Design feature architecture')
impl = Task(subagent_type='developer-agent', prompt=f'Implement based on: {design}')
review = Task(subagent_type='code-reviewer', prompt=f'Review: {impl["files_modified"]}')
```

### Pattern 3: Parallel Agents (Complex, independent tasks)

```python
# Multiple features with no shared files
Task(subagent_type='developer-agent', prompt='Implement feature A', run_in_background=True)
Task(subagent_type='developer-agent', prompt='Implement feature B', run_in_background=True)
# Wait for both, then run QA
```

## Autonomy Levels

| Level | Description | User Involvement |
|-------|-------------|-----------------|
| Level 1 | Orchestrator direct execution | N/A |
| Level 2: Low | Agent asks frequently | HIGH |
| Level 3: Medium | Agent asks when blocked | LOW |
| Level 4: High (Default) | Agent rarely asks | MINIMAL |
| Level 5: Full | Agent never asks | NONE |

## Key Insight

**Isolated execution contexts prevent compound errors.** Each agent starts fresh, with only the context it needs. If it fails, only its work is affected — not the entire session.
