# Progressive Disclosure

> **Load only what you need, when you need it.**

## Core Principle

Never bulk-load documentation. Load progressively:
1. INDEX.md (overview)
2. Specific files as needed
3. Deep dives only when required

## 3-Level Loading Pattern

### Level 1: Overview (Always Load First)
- Project INDEX.md or CLAUDE.md
- `.claude/skills/INDEX.md`

### Level 2: Context (Load on Demand)
- Architecture docs
- Feature specs
- Orchestrator docs (this directory)

### Level 3: Deep Dive (Load Only When Needed)
- Agent definitions
- Detailed specifications
- Historical decisions

## Token Savings

| Pattern | Tokens | Savings |
|---------|--------|---------|
| Bulk load all docs | ~15,000 | Baseline |
| Progressive (Level 1 only) | ~2,000 | 87% reduction |
| Progressive (Level 1+2) | ~5,000 | 67% reduction |
| Progressive (all levels) | ~8,000 | 47% reduction |

## Why This Matters

Claude Code has a finite context window. Every token spent on unnecessary documentation is a token not available for actual work. Progressive disclosure ensures:

- **Faster responses** — Less context to process
- **More accurate work** — Less noise, more signal
- **Longer sessions** — Context window lasts longer before compression
