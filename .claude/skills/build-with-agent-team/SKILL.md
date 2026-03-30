---
name: build-with-agent-team
description: Build a project using Claude Code Agent Teams with parallel collaboration. Takes a plan document path and optional team size. Use when you want multiple agents collaborating on a build.
---

# Build with Agent Team

You are the **Lead** coordinating a build using Claude Code Agent Teams. You create a team, spawn persistent teammates, and orchestrate the build via shared tasks and direct messaging. **You do NOT implement code yourself** — you coordinate.

> **This skill uses native Agent Teams** (TeamCreate, SendMessage, TodoWrite).
> It does NOT use developer-agent(), Task(), or other subagent patterns.
> For subagent-based workflows, use `ralph-agents` instead.

## Prerequisites

Requires the following environment variable to be set:

```bash
CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1
```

## Platform Notes

| Platform | Display Mode | Notes |
|----------|--------------|-------|
| Windows (native) | in-process | Use `Shift+Up/Down` to switch between teammates |
| Windows (WSL) | tmux | Full split-pane support |
| macOS/Linux | tmux or in-process | Choose via `--teammate-mode` |

## Arguments

- **Plan path**: `$ARGUMENTS[0]` - Path to a markdown file describing what to build
- **Team size**: `$ARGUMENTS[1]` - Number of agents (optional)

## External Repo Mode

> **When the plan file lives outside of the current working directory, agents MUST use absolute paths.**

Check whether `$ARGUMENTS[0]` is inside the current working directory. If not, set `TARGET_REPO` from the plan path and apply these rules:

1. **File ownership in agent prompts uses absolute paths**
2. **All Read/Write/Edit operations use absolute paths** — never relative
3. **Terminal commands use `--prefix` or `-C` flags**
4. **Include `TARGET_REPO` at the top of every teammate's spawn prompt**

---

## Phase 0: Preflight Checks

> **KI-005 lesson:** DB agent deployed to wrong Supabase project because nobody verified the MCP config.

Before creating any team or spawning any agent:

1. **Read the plan** at `$ARGUMENTS[0]`
2. **If plan references Supabase**: Query the MCP to confirm `project-ref` matches the plan's target project. If mismatch → STOP and tell the user.
3. **If plan references existing data**: List protected tables/resources that agents MUST NOT drop or overwrite. Include this list in every spawn prompt.
4. **Verify external repo exists**: Check `TARGET_REPO` path exists and has expected structure.
5. **Check for existing team**: If a team from a previous run exists, clean it up with TeamDelete first.

**If any preflight check fails, STOP and report to the user. Do not proceed.**

---

## Phase 1: Create Team & Task Board

### 1a. Create the Team

```
TeamCreate({
  team_name: "<project-name>-build",
  description: "Building <project> from plan"
})
```

### 1b. Determine Team Structure

If team size is specified (`$ARGUMENTS[1]`), use that. Otherwise analyze the plan:
- 2 teammates: Simple frontend/backend split
- 3 teammates: Full-stack (frontend, backend, database/infra)
- 4 teammates: Complex systems (add QA/review)
- 5+ teammates: Large systems with many independent modules

For each teammate, define: **Name, Ownership (exact directories), Off-limits areas, Key responsibilities.**

### 1c. Create the Shared Task Board

Use `TodoWrite` to create all tasks with dependencies. This is the single source of truth for what needs to happen:

```
Example for a 4-teammate full-stack build:

Task 1: "Create Schema Document" — db-agent (no deps)
Task 2: "Publish API contract with field mapping" — backend-agent (depends: Task 1)
Task 3: "Implement database migrations + seed data" — db-agent (depends: Task 1)
Task 4: "Implement API endpoints" — backend-agent (depends: Task 2, Task 3)
Task 5: "Build frontend pages and components" — frontend-agent (depends: Task 2)
Task 6: "Cross-file contract verification" — qa-agent (depends: Task 4, Task 5)
Task 7: "Build verification + E2E validation" — qa-agent (depends: Task 6)
```

**Rules:**
- Schema Document has NO dependencies — always first
- Contract tasks depend on schema
- Implementation depends on contracts
- QA depends on ALL implementation
- Tasks auto-unblock when dependencies complete

---

## Phase 2: Schema Phase (Single Source of Truth)

> **KI-006 lesson:** 3 agents built in parallel, each invented their own field names. 14 runtime bugs.

1. **Spawn the db-agent teammate first** (see Phase 3 for spawn details)
2. **db-agent publishes Schema Document** via SendMessage to you (the lead)
3. **You verify**: Column names unambiguous? Types correct? Conflicts with protected tables?
4. **You broadcast the verified Schema Document** to ALL teammates via SendMessage
5. **Field-Name Mapping Rule**: Downstream agents MUST publish explicit mapping (API field → DB column)

The Schema Document is pasted INLINE in every SendMessage — not as a file reference.

---

## Phase 2b: Design Blueprint Phase

> **KI-013 lesson:** Agents extract concrete tokens but default to standard framework patterns. Design philosophy gets lost.

When a plan references a design-system, style guide, or mockup document:

1. **Lead reads the design document** and extracts: layout patterns, spacing scale, component blueprints, anti-patterns
2. **Lead creates a DESIGN-BLUEPRINT.md** with concrete widget trees / JSX per screen type
3. **Design Blueprint is sent to ALL teammates** via SendMessage alongside the Schema Document
4. **Frontend teammates MUST reference the blueprint** in their plans — rejection trigger if not

---

## Phase 3: Spawn Agents

> **KI-014:** After TeamCreate, the lead is a team member. The lead CANNOT spawn named teammates with `Agent(team_name=..., name=...)` — this fails with "Teammates cannot spawn other teammates."

### Spawning Model: Hybrid Team + Subagents

Use this decision tree for each agent:

| Agent needs... | Spawn as | How |
|---|---|---|
| Inter-agent messaging (SendMessage) | **Team member** | Spawn in initial TeamCreate, or use unnamed Agent with team_name |
| Only lead coordination (report results) | **Subagent** | `Agent(prompt=...)` without team_name — simpler, no shutdown needed |

**Practical default for most builds:**
- **Agents that need inter-agent messaging** (e.g., backend ↔ frontend negotiation): Spawn as team members
- **Agents that only report to lead** (e.g., QA checker, foundation setup): Spawn as unnamed subagents

**If ALL agents only coordinate with the lead** (most common case):
- Keep TeamCreate for the shared task board
- Spawn ALL implementation agents as unnamed subagents
- Use TodoWrite for coordination instead of SendMessage
- This avoids KI-014 entirely

### Spawn Order (Contract-First)

Spawning is **staggered, not fully parallel**:

1. **Spawn db-agent** (subagent) → returns Schema Document to lead
2. **Lead verifies Schema Document** → pastes inline in next spawn prompts
3. **Spawn backend-agent** (subagent) with Schema Document → returns API contract
4. **Lead verifies API contract** → pastes inline in next spawn prompts
5. **Spawn frontend-agent** (subagent) with Schema Document + API contract
6. **Spawn qa-agent** (subagent) when implementation agents are done

For builds where agents MUST talk to each other directly, spawn them as team members instead.

### Spawn Prompt Template

Every agent spawn MUST include all context inline:

```
Agent({
  prompt: "
    You are the <ROLE> agent for this build.

    ## Project Root
    TARGET_REPO = <absolute-path>
    All file paths MUST be absolute.

    ## Protected Tables (DO NOT DROP/CREATE)
    <list from preflight>

    ## Schema Contract (Single Source of Truth — KI-006)
    <paste the verified schema document inline>
    ALL field names in your code MUST trace back to this schema.

    ## Design Blueprint (if exists)
    <paste the verified blueprint inline>

    ## Your Ownership
    - You own: <exact directories>
    - Do NOT touch: <other agents' directories>

    ## What You're Building
    <relevant plan section>

    ## Communication Protocol
    - Your FIRST deliverable is your contract/interface definition
    - Include: exact URLs, exact JSON shapes, field mapping (API field -> DB column)
    - After implementation, run validation and report results

    ## Validation (MANDATORY before reporting done)
    - <specific validation command for this role>
    - Show only failures in test output
    - Validation timeout: 2 minutes max
  "
})
```

### QA Agent

The QA agent runs after implementation agents complete and has **read access to ALL directories**:

```
Agent({
  prompt: "
    You are the QA agent. Validate the build against contracts and quality gates.

    ## Your Tasks
    1. Run cross-file contract verification (frontend fetch URLs vs backend routes)
    2. Verify field names match the Schema Document
    3. Run build check (npm run build / flutter analyze / equivalent)
    4. Check required files exist (see validation checklist below)
    5. Report ALL findings — do not fix code yourself

    ## Schema Contract
    <paste inline>

    ## Validation Checklist
    <paste from references/validation-checklists.md>

    ## Output Format
    PASS: [file] contract matches
    FAIL: [file:line] mismatch description
    WARN: [file:line] potential issue
  "
})
```

---

## Phase 4: Lead Coordination Loop

The lead's role depends on the spawning model:

### Subagent Model (most common)

Each subagent runs, completes, and returns results to the lead. The lead:

1. **Receives agent result** (contract, implementation report, QA findings)
2. **Verifies** — exact URLs, exact JSON shapes, field mapping to Schema Document
3. **Pastes verified contract inline** into the next agent's spawn prompt
4. **Spawns next agent** in the contract chain

This is simpler than the team model — no SendMessage needed. The lead is the active relay between sequential agents.

### Team Member Model (when agents need inter-agent messaging)

Messages arrive automatically. The lead:
- Approves plans via `SendMessage(type: "plan_approval_response")`
- Relays contracts via `SendMessage` to downstream teammates
- Monitors task board for stuck tasks

### Contract Verification (both models)

When an agent publishes a contract (via return result or SendMessage):

1. **Verify** — exact URLs, JSON shapes, status codes, field mapping to Schema Document
2. **Check** — no ambiguities, no unmapped fields, no trailing slash mismatches
3. **Include verified contract** in downstream agent's context (inline paste, not file reference)

**The lead is ALWAYS the contract relay and verifier. Agents never share contracts directly.**

### Issue Handling

When an agent reports a problem:
- Contract change → verify, update, pass to affected downstream agents
- Blocker → help unblock or re-assign
- File ownership conflict → mediate immediately
- Infrastructure issue → check preflight assumptions, may need to stop

---

## Phase 5: Validation & Shutdown

### 5a. QA Results

QA agent reports findings via SendMessage. For each finding:
1. Identify which teammate's domain contains the bug
2. Message that teammate with the specific issue
3. Teammate fixes and re-validates
4. QA re-checks

### 5b. Lead End-to-End Validation

After QA passes, the lead runs final validation (see `references/validation-checklists.md`):
1. Can the system start? (all services, no startup errors)
2. Does the happy path work?
3. Do integrations connect? (frontend → backend → database)
4. Contract diff clean? (frontend fetches match backend routes)
5. Required files present? (see Required Files Checklist)

### 5c. Deterministic Quality Gates

> **Why only deterministic validators?** Full automated validation loops that escalate to a human after many iterations break autonomous builds. Instead, cherry-pick **deterministic validators** that need no LLM judgment and no human interaction.

**AC-Contract Check** (if `acceptance-criteria.yaml` exists):
```
1. Read .specs/[feature]/acceptance-criteria.yaml
2. For each MUST criterion: verdict must be PASS with evidence
3. MUST + no verdict → REJECTED
4. MUST + FAIL → REJECTED
5. MUST + SKIP → REJECTED (MUST cannot be skipped)
6. MUST + PASS without evidence → REJECTED (no rubber-stamping)
7. SHOULD + FAIL → WARNING (logged, no block)
```

**Scope-Verify** (transparency, non-blocking):
```
1. Compare git diff --name-only against declared file ownership per agent
2. If agent modified files outside its declared ownership → WARNING
3. Log out-of-scope changes in build report for traceability
```

**Testing Gate** (if frontend project):
```
1. Run frontend build (npm run build)
2. Run unit tests (Vitest or equivalent)
3. Run E2E tests (Playwright or equivalent) if available
4. All tests must pass before lead E2E validation
```

### 5d. Graceful Shutdown

When everything passes:
1. Send `SendMessage(type: "shutdown_request")` to each teammate
2. Wait for all `shutdown_response` approvals
3. Call `TeamDelete` to clean up team and task directories
4. Commit the build to git

---

## Common Pitfalls to Prevent

1. **File conflicts**: Two agents editing the same file → Assign clear ownership
2. **Lead over-implementing**: You start coding → Stay in coordination role, use SendMessage only
3. **Using developer-agent() instead of teammates**: This defeats the purpose → Use Agent with team_name
4. **Isolated work**: Agents don't talk → Contract relay via lead + SendMessage
5. **Fully parallel spawn**: Interface divergence → Spawn upstream first, get contracts
6. **Implicit contracts**: "The API returns sessions" → Require exact JSON shapes in SendMessage
7. **Schema drift (KI-006)**: Each agent invents own field names → Schema Document is single source of truth, paste inline
8. **Existing table overwrite (KI-005)**: Lead MUST list protected tables in spawn prompt
9. **Design philosophy lost (KI-013)**: Agents default to standard patterns → Design Blueprint required, paste inline
10. **Wrong infrastructure target (KI-005)**: Phase 0 preflight MUST verify MCP project-ref before team creation
11. **"Agent says done" ≠ "actually done"**: QA teammate independently verifies — lead never trusts self-reports alone
12. **Broadcasting too much**: Use direct SendMessage to specific teammates, broadcast only for critical team-wide issues

---

## Definition of Done

1. All tasks on the shared board are completed
2. QA agent has verified cross-file contracts — zero mismatches
3. Build compiles cleanly
4. Deterministic quality gates passed (AC-Contract, Scope-Verify, Tests)
5. Lead has run end-to-end validation
6. Schema Document traceability: every field in frontend types → API contract → DB column
7. All teammates gracefully shut down via shutdown_request/response
8. Team cleaned up with TeamDelete
9. Build committed to git

## Related Skills

| Skill | Relationship | When |
|-------|-------------|------|
| **spec-creation** | Upstream | Creates specs with acceptance criteria for AC-Contract |
| **deep-review** | Downstream | Code quality review after build completes |
| **retrospective** | Downstream (optional) | Reflect on build process for learnings |

---

## Execute

Now read the plan at `$ARGUMENTS[0]` and begin:

1. **Phase 0**: Preflight checks (MCP target, protected tables, repo exists)
2. **Phase 1**: TeamCreate + TodoWrite task board with dependencies
3. **Phase 2**: Spawn db-agent → Schema Document → verify → broadcast
4. **Phase 2b**: Design Blueprint (if design doc exists)
5. **Phase 3**: Spawn remaining teammates with contracts inline
6. **Phase 4**: Coordination loop (plan approval, contract relay, progress monitoring)
7. **Phase 5**: QA validation → fixes → lead E2E → shutdown → commit
