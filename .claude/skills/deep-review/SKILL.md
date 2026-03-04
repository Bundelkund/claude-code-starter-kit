---
name: deep-review
version: 2.0.0
description: Entropy-reducing code review with 9 sequential subagents. Each layer reviews through isolated lens with fresh context.
triggers:
  - deep review
  - code review
  - review changes
  - pr review
allowed-tools:
  - Read
  - Grep
  - Glob
  - Bash(git:*)
  - Task
---

# Deep Review Skill

## Philosophy

"If a staff engineer was designing this from scratch, knowing everything they know now — is this how they would build it?"

Favors deletion and consolidation over complexity. The goal is entropy reduction: fewer moving parts, clearer contracts, higher signal-to-noise in the codebase.

## Scope Detection (Automatic)

Run `git diff` to determine scope. If no diff, ask user for explicit scope before proceeding.

## 9 Review Layers

### High-Impact (always run)

**Layer 1: Architecture & Boundaries**
- Structural soundness and module boundaries
- Separation of concerns
- Cohesion and coupling between modules
- Whether the abstraction level is appropriate for the problem

**Layer 2: Data Flow & Contracts**
- API contracts between layers
- Cross-file contract validation
- MANDATORY: When a type/interface changes in one file, verify ALL consumers match
- Schema drift between data access and business logic layers

**Layer 3: Testability**
- Structural capacity for verification
- Dependency injection patterns
- Test isolation (no shared mutable state)
- Whether side effects are controlled and injectable

**Layer 4: Security & Trust Boundaries**
- Authentication and authorization enforcement
- Data integrity at trust boundaries
- Input sanitization and output encoding
- Secrets and sensitive data handling

### Medium-Impact (run if relevant)

**Layer 5: Correctness & Safety**
- Logic errors and off-by-one bugs
- Edge cases and null handling
- Error propagation and recovery
- Race conditions in async code

**Layer 6: Test Coverage**
- Missing tests for changed behavior
- Test/implementation divergence (tests that pass but test the wrong thing)
- Happy path vs. failure path coverage

**Layer 7: Performance & Efficiency**
- N+1 queries
- Unnecessary re-renders (React/UI contexts)
- Memory leaks and unbounded growth
- Expensive operations in hot paths

### Lower-Impact (time permitting)

**Layer 8: Observability & Operability**
- Logging completeness at decision points
- Monitoring hooks for critical operations
- Error reporting with actionable context

**Layer 9: Code Hygiene**
- Dead code and unused exports
- Duplication that should be consolidated
- Incomplete migrations
- Zombie migration detection: new factory/pattern introduced but old direct calls still active

## Triage Matrix

| Change Type | Skip Layers |
|---|---|
| Pure styling changes | 4, 5, 7 |
| Documentation only | 1–8 |
| New feature | Run all |
| Bug fix | Prioritize 2, 5, 4 |

## Negative Checks (Missing Standard Files)

Identify MISSING files that should exist given the project type:

- `postcss.config.js` — required for Tailwind CSS projects
- `.env.example` — required for any app with environment variables
- Migration files — required for schema changes
- Index/barrel files — required for module directories

## Review-to-Task Pipeline

After completing all relevant layers, output findings as ready-to-copy YAML task blocks:

```yaml
- id: DR-XX.N
  title: "[Finding title]"
  priority: P0/P1/P2
  status: proposed
  files:
    - file1.ts
    - file2.ts
```

**Tasks are NOT written automatically.**

Always ask the user before writing:

> "Review complete. X critical, Y warnings found. Should I add these tasks to tasks.yaml?"

## 6 Anti-Patterns to Flag

1. **Additive fixes** — adding code to work around a bug instead of fixing the root cause
2. **Premature abstraction** — creating helpers or utilities for a one-time operation
3. **Dead feature flags** — flags that are always `true` or always `false` in the codebase
4. **Import hoarding** — importing symbols that are never used
5. **Comment archaeology** — commented-out code left "just in case"
6. **Zombie migration** — new pattern introduced but old code paths not updated alongside it

## Known Issues Feed

After review, surface any systemic patterns (P0/P1 severity) to `known-issues.md`.

**ONLY on explicit user confirmation.** Never write to `known-issues.md` automatically.
