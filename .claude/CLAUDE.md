# Project Name

> Brief description of your project. Update this section to match your codebase.

## Why This Architecture

**Problem**: LLMs are probabilistic. 90% accuracy per step = 59% over 5 steps.

**Solution**:
- Push complexity into **autonomous agents** (isolated execution)
- Track recurring problems via **Known Issues** (review skills feed findings)
- Load context via **Progressive Disclosure** (only what's needed)
- Use **deterministic hooks** for enforcement (no forgotten steps)

## What (Tech Ecosystem)

> Customize this section for your project:

- **Tech stack**: [e.g., Next.js/React (TS), Python (FastAPI), Supabase]
- **Project structure**: `src/` for code, `docs/` for documentation
- **External repos**: Located via Working Directories in session environment, never hardcode paths

## How (Build & Verify)

```bash
# Add your project's build/test commands here
npm run build
npm test
```

## Rules

| Rule | Forbidden | Required |
|------|-----------|----------|
| Progressive Disclosure | Bulk-loading all docs | `INDEX.md` first, then drill down |
| Delegation >5 min | Long tasks in main context | Spawn agents (compound error isolation) |
| Skills First | Ad-hoc implementation | Check `.claude/skills/INDEX.md` before coding |
| Git Hygiene | `*.backup` files, dates in filenames | kebab-case, clean commits |
| External repos | `cd /repo`, hardcoded paths in docs | `git -C`, `npm --prefix`; resolve paths from Working Directories |
| Parallel agents | Same files from multiple agents | Each agent modifies DIFFERENT files |
| Plan Mode Default | Jumping into 3+ step tasks | Enter plan mode, present approach first |
| Verify Before Done | Marking tasks done unverified | Prove it works (run, test, check) |
| Known Issues | Ignoring recurring problems | Review skills feed P0/P1 to `known-issues.md` |

## Deep Dives (read only when relevant)

| Topic | File |
|-------|------|
| Skills Registry | [skills/INDEX.md](skills/INDEX.md) |
| Progressive Disclosure | [orchestrator/progressive-disclosure.md](orchestrator/progressive-disclosure.md) |
| Known Issues | [known-issues.md](known-issues.md) |
| Memory System | [orchestrator/memory-system.md](orchestrator/memory-system.md) |
| Multi-Agent Workflows | [orchestrator/multi-agent-workflows.md](orchestrator/multi-agent-workflows.md) |
| Quality Gates | [orchestrator/quality-gates.md](orchestrator/quality-gates.md) |
