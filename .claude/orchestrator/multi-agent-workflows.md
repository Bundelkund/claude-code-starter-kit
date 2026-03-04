# Multi-Agent Workflows

> Patterns for coordinating multiple autonomous agents.

## Workflow Types

### 1. Sequential Workflow
```
Agent A → Agent B → Agent C
```
**Use case**: Dependencies between agents (architect → developer → reviewer)

### 2. Parallel Workflow
```
Agent A + Agent B + Agent C (concurrent)
```
**Use case**: Independent tasks (feature A + feature B + feature C)

**Critical rule**: Parallel agents MUST modify DIFFERENT files. Shared file access = race conditions.

### 3. Pipeline Workflow
```
Agent A → (Agent B + Agent C) → Agent D
```
**Use case**: Mixed dependencies (design first, then parallel implementation, then integration)

## Coordination Patterns

### Pattern A: Fire-and-Forget
```python
Task(subagent_type='developer-agent', prompt='Background task', run_in_background=True)
```
**When**: Non-blocking background work, results not needed immediately.

### Pattern B: Spawn-and-Wait
```python
result = Task(subagent_type='developer-agent', prompt='Critical task')
# Use result before continuing
```
**When**: Need result before proceeding.

### Pattern C: Spawn-Multiple-Wait-All
```python
id_a = Task(..., prompt='Task A', run_in_background=True)
id_b = Task(..., prompt='Task B', run_in_background=True)
result_a = TaskOutput(id_a)
result_b = TaskOutput(id_b)
```
**When**: Parallel work, need all results before next step.

## Decision Matrix

| Task Characteristics | Recommended Workflow |
|----------------------|----------------------|
| Single feature, simple | Sequential (developer → reviewer) |
| Single feature, complex | Sequential (architect → developer → qa → reviewer) |
| Multiple independent features | Parallel (developer + developer + ...) |
| Large refactor | Sequential (architect → developer → qa) |
| Full-stack feature | Pipeline (contracts → parallel impl → integration) |

## Performance

| Workflow | Total Time | Token Cost |
|----------|-----------|------------|
| Sequential | Sum of all agents | Same |
| Parallel | Max of all agents | Same |
| Pipeline | Mixed | Same |

Parallel workflows are faster with the same token cost. Use them whenever tasks are truly independent.

## File Collision Prevention

Before spawning parallel agents, verify no shared files:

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

**Lesson learned**: 4 agents editing 1 shared file = guaranteed conflicts. 4 agents editing 4 separate files = clean parallel execution.
