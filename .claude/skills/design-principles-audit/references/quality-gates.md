# Quality Gates

| Metrik | Pass | Warn | Fail |
|--------|------|------|------|
| Files >500 LOC | 0 | 1-3 | >3 |
| Files >1000 LOC | 0 | 0 | >0 |
| Shallow Wrappers (pass-through functions) | 0-2 | 3-5 | >5 |
| Direct Provider Imports (outside Factory) | 0-1 | 2-3 | >3 |
| Circular Dependencies | 0 | 0 | >0 |
| Silent Catches (return empty) | 0 | 1-2 | >2 |
| Bare `except:` | 0 | 0 | >0 |
| APIs forcing defensive Caller-Checks | 0-2 | 3-5 | >5 |
| `Dict[str, Any]` at Module Boundaries | 0-2 | 3-5 | >5 |
| DB Access outside Repository Layer | 0 | 1-2 | >2 |

**Gate-Ergebnis:**
- Alle Pass = Approved
- Mind. 1x Warn, kein Fail = Approved with Notes
- Mind. 1x Fail = Blocked until fixed

## Report Template

```markdown
# Design Principles Audit: [Projekt]

## Summary

| Dimension | Status | Issues |
|-----------|--------|--------|
| 1. Single Responsibility | WARN | 2 God Files (>500 LOC) |
| 2. Dependency Direction | CRITICAL | 3 direct Anthropic imports |
| 3. Coupling & Cohesion | WARN | crew.py Fan-Out=12 |
| 4. Interface Contracts | INFO | 5 untyped boundaries |
| 5. Error Boundaries | CRITICAL | 3 silent catches |
| 6. Abstraction Leakage | WARN | DB access in orchestrator |

## Critical Issues (Must Fix)
[Details with line references]

## Warnings (Should Fix)
[Details]

## Design Health Score
[Pass / Approved with Notes / Blocked]

## Staff Engineer Question
> "If I needed to swap the LLM provider tomorrow, how many files would I touch?"
Answer: [Number] files — [assessment]
```
