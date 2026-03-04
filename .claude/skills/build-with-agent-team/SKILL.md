---
name: build-with-agent-team
version: 1.0.0
description: Build a project using Claude Code Agent Teams with parallel collaboration. EXPERIMENTAL.
triggers:
  - agent team
  - build with team
  - team build
  - swarm
argument-hint: "[plan-path] [num-agents]"
disable-model-invocation: true
---

# Build with Agent Team Skill

## Prerequisites

Requires the following environment variable to be set:

```bash
CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1
```

## Usage

```
/build-with-agent-team path/to/plan.md 3
```

Arguments:
- `plan-path` — path to a markdown file describing the project to build
- `num-agents` — number of agents to spawn (2–5 recommended)

## Core Protocol: Contract-First, Build-Second

Contracts must exist before any implementation begins. Interfaces discovered during implementation are discovered too late.

## 6 Phases

### Phase 1: Contracts (Sequential, Lead-Orchestrated)

1. Read plan, determine team structure (2–5 agents based on scope)
2. Map contract chain in dependency order: Database → Backend → Frontend (upstream first)
3. **Staggered spawning:**
   - Spawn upstream agents first (database layer, then backend)
   - Each upstream agent's FIRST task = define and publish their contract via `SendMessage` to the lead
   - Lead verifies contract completeness before spawning downstream agents
4. Lead relays contracts to downstream agents — agents do NOT message each other directly
5. Lead runs contract diff before approving downstream spawn: compare declared API shapes vs. what was actually implemented

**Lead Verification Checklist for API Contracts:**

- Are URLs exact, including trailing slashes?
- Is the response shape explicit (full JSON structure, not "the usual format")?
- Are all event types documented with exact JSON (SSE/WebSocket)?
- Are error responses specified (HTTP status codes + body shape)?
- Are streaming semantics clear (accumulated vs. per-chunk delivery)?

### Phase 2: Implementation (Parallel)

Each agent builds their assigned slice with their contracted interface as the acceptance boundary.

Agents work in parallel only after contracts are verified and relayed.

### Phase 3: Pre-Completion Contract Diff

Before declaring implementation complete, run a contract diff:
- Compare actual API calls in the consuming layer vs. the documented contracts
- Flag any shape mismatches, missing fields, or undocumented endpoints

### Phase 4: Cross-Review

Agents review each other's integration points (not their own code).

Routed through lead — agents do not coordinate directly.

### Phase 5: Integration Testing

End-to-end validation. Must confirm:
- Required files present (see Validation Checklist below)
- Cross-file contract shapes match on both producer and consumer sides
- Full build succeeds (not just unit tests)
- No `console.error` output at runtime

### Phase 6: Cleanup

- Merge worktrees
- Final commit with conventional commit message
- Archive or close agent sessions

## Validation Checklist

| Check | Description |
|---|---|
| Required files present | `postcss.config.js`, `.env.example`, migration files, barrel index files |
| Cross-file contract match | Interface shapes are identical on both sides of every boundary |
| Build succeeds | Full build, not just tests |
| No console errors | Runtime smoke test passes clean |

## 10 Common Pitfalls

1. **File conflicts** — assign explicit file ownership per agent; no shared files
2. **Lead over-implementing** — lead stays in Delegate Mode; does not write feature code
3. **Isolated work** — agents must publish contracts through lead relay, not assume shared understanding
4. **Fully parallel spawn** — spawning all agents simultaneously before contracts exist causes interface divergence
5. **Implicit contracts** — "the usual format" is not a contract; require exact JSON shapes
6. **Orphaned cross-cutting concerns** — explicitly assign ownership of auth, error handling, logging, and shared utilities
7. **Per-chunk vs. accumulated streaming** — clarify streaming data semantics upfront; consumers handle these differently
8. **Hidden UI elements** — add `aria-label` attributes; document expected DOM structure for integration tests
9. **Late contract sharing** — rework cost increases exponentially with delay; contracts must exist before any implementation starts
10. **"Tell them to talk to each other"** — agents will not reliably coordinate peer-to-peer; always relay through the lead
