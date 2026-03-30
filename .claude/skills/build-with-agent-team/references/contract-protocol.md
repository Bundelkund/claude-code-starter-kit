# Contract-First Protocol & Spawn Details

## Contract-First Protocol for Agent Teams

**CRITICAL LESSON:** Agents that build in parallel WILL diverge on interfaces (endpoint URLs, response shapes, trailing slashes, data storage semantics) unless they agree on contracts FIRST. The lead must enforce a **contract-first, build-second** protocol.

> **This protocol uses native Agent Teams** (TeamCreate, SendMessage, shared task board).
> Teammates are spawned with `Agent(team_name=..., name=...)` and communicate via `SendMessage`.
> They are persistent (not one-shot subagents) and can receive follow-up messages.

### Identify the Contract Chain

Before spawning anyone, map out the interface dependency chain:

```
Database → publishes Schema Document → ALL agents
Backend → publishes API contract (with field mapping) → Frontend
```

Agents UPSTREAM in this chain must publish their contract BEFORE downstream agents start building. This means spawning is **staggered, not fully parallel**.

### Spawn Order

1. **Spawn DB agent first** → receives Schema Document (Step 4a)
2. **Lead verifies Schema Document** and distributes to all agents (Step 4b)
3. **Spawn backend agent** with Schema Document → publishes API contract with field mapping
4. **Lead receives and verifies API contract** — check for ambiguities, missing details, unmapped fields
5. **Lead forwards verified API contract + Schema Document to downstream agents**
6. **Only then spawn frontend/other agents** with both contracts included in their prompt

### Lead as Active Contract Relay

**Do NOT just tell agents "share your contract with the other agent."** This fails because:
- The upstream agent may finish and share too late
- The downstream agent may already be building with wrong assumptions
- Messages between agents may be missed or unclear

Instead, the lead must:
1. Receive the contract from the producing agent
2. **Verify it** — check for: exact URLs with trailing slashes, exact JSON response shapes, exact status codes, SSE event format, any envelope wrappers like `{session: {...}, messages: [...]}`
3. **Forward it to consuming agents** with explicit instructions: "Build to this contract exactly. Do not deviate."

### Identify Cross-Cutting Concerns

Some behaviors span multiple agents and WILL fall through the cracks unless explicitly assigned. Before spawning, identify these from the plan and assign ownership:

Common cross-cutting concerns:
- **Streaming data storage**: If backend streams chunks to frontend, should chunks be stored individually in the DB or accumulated into one row? (Affects how frontend renders on reload)
- **URL conventions**: Trailing slashes, path parameters, query params — both sides must match exactly
- **Response envelopes**: Flat objects vs nested wrappers — both sides must agree
- **Error shapes**: How errors are returned (status codes, error body format)
- **UI accessibility**: Interactive elements need aria-labels for automated testing

Assign each concern to ONE agent with instructions to coordinate with the other.

### Spawn Prompt Structure

```
You are the [ROLE] teammate for this build.
You are part of team "[project]-build". Use SendMessage to communicate with teammates by NAME.

## Project Root (External Repo Mode)
TARGET_REPO = <absolute-path-to-project>
All file paths MUST be absolute and start with TARGET_REPO.
Use `npm --prefix "TARGET_REPO" run build` and `git -C "TARGET_REPO" status` for terminal commands.

## Protected Tables (DO NOT DROP/CREATE — data exists)
[Lead fills this list from plan context. Example:]
- network_people (contains live user data — READ schema only, never CREATE/DROP)
- [other tables with existing data]
If unsure whether a table exists, query it first. Never CREATE a table without confirming it doesn't already exist.

## Schema Contract (Single Source of Truth) — KI-006
[Lead pastes the verified Schema Document from the DB agent here]
ALL field names in your code MUST trace back to this schema.
If you use a different name externally (e.g., API field "summary" for DB column "cv_summary"),
you MUST document the mapping explicitly.
DO NOT invent field names that don't exist in the schema.

## Your Ownership
- You own: [TARGET_REPO/path/to/directory]
- Do NOT touch: [TARGET_REPO/path/to/other/directory]

## What You're Building
[Relevant section from plan]

## Mandatory Communication (REQUIRED)

### Before You Build
- Your FIRST deliverable is your [API contract / schema / interface / field mapping]
- Send it to the lead via SendMessage BEFORE writing implementation code
- Include: exact URLs (with trailing slashes if applicable), exact request/response JSON shapes, status codes, SSE event formats
- **Include explicit field mapping**: API field → DB column for every field you expose
- Wait for the lead to confirm before proceeding

### The Contract You Must Conform To
[Include the upstream agent's verified contract here]

### Cross-Cutting Concerns You Own
[Explicitly list integration behaviors this agent is responsible for]

## Coordination (via SendMessage)
- Message [other teammate] when: [trigger]
- Ask [other teammate] about: [dependency]
- Challenge [other teammate]'s work on: [integration point]
- All coordination goes through SendMessage — plain text output is NOT visible to other teammates
```

---

## Collaboration Phases

### Phase 1: Contracts (Sequential, Lead-Orchestrated)

Spawn agents in dependency order. Each agent's first task is publishing their contract:

1. **Database agent** → already published Schema Document in Phase 0 → now publishes function signatures
2. **Backend agent** → receives Schema Document + DB functions → publishes API contract with **explicit field mapping** (API field → DB column) → lead verifies mapping against Schema Document → forwards to frontend
3. **Frontend agent** → receives verified API contract + Schema Document → builds to match exactly. Frontend types MUST map to API fields (which map to DB columns)

**Lead verification checklist for API contracts:**
- Are URLs exact, including trailing slashes? (e.g., `POST /api/sessions/` vs `POST /api/sessions`)
- Is the response shape explicit? (e.g., `{"session": {...}, "messages": [...]}` NOT just "returns session with messages")
- Are all SSE event types documented with exact JSON?
- Are error responses specified? (404 body, 422 body, etc.)
- Are there any streaming storage semantics to clarify? (accumulated vs per-chunk)

### Phase 2: Implementation (Parallel where safe)

Once contracts are verified, agents build in parallel. They MUST:
- Send a message to the lead when they discover something that affects the contract
- Ask before deviating from the agreed contract
- Flag cross-cutting concerns that weren't anticipated

### Phase 3: Pre-Completion Contract Verification

Before any agent reports "done", the lead runs a **contract diff**:
- "Backend: what exact curl commands test each endpoint?"
- "Frontend: what exact fetch URLs are you calling with what request bodies?"
- Lead compares and flags mismatches BEFORE integration testing

### Phase 4: Polish (Cross-Review)
Each agent reviews another's work:
- Frontend reviews Backend API usability
- Backend reviews Database query patterns
- Database reviews Frontend data access patterns

---

## Collaboration Anti-Patterns

**Anti-pattern 1: Fully parallel spawn** (agents diverge)
```
Lead spawns all 3 agents simultaneously
Each agent builds to their own assumptions
Integration fails on URL mismatches, response shape mismatches
```

**Anti-pattern 2: Late contract sharing** (rework required)
```
Backend finishes → sends API contract to frontend
Frontend already built with wrong URLs/shapes → has to redo work
```

**Anti-pattern 3: "Tell them to talk"** (they won't reliably)
```
Lead tells backend "share your contract with frontend"
Backend sends contract but frontend already built half the app
```

**Good pattern: Contract-first with lead relay**
```
Backend publishes contract → Lead verifies → Lead forwards to frontend with "build to this exactly"
Frontend builds to verified contract → zero integration mismatches
```

**Good pattern: Active collaboration**
```
Agent A: "Here's my API contract — Agent B, does this work for you?"
Agent B: "The response shape needs a 'metadata' field for pagination"
Agent A: "Good catch, updating now"
Agent C: "I see you need user.email — I'll add an index for that query"
```

---

## Task Dependency Model

> **Source:** Claude Code Agent Teams native task dependency system. Replaces manual lead sequencing.

### Why Dependencies > Manual Sequencing

The lead manually sequencing (spawn DB → wait → spawn backend → wait → spawn frontend) creates a bottleneck. Native task dependencies allow the system to auto-unblock tasks when predecessors complete.

### Dependency Declaration

When creating the shared task list, declare dependencies explicitly:

```
Task 1: "Create Schema Document"
  assignee: db-agent
  depends_on: []

Task 2: "Publish API contract with field mapping"
  assignee: backend-agent
  depends_on: [Task 1]

Task 3: "Implement database CRUD + migrations"
  assignee: db-agent
  depends_on: [Task 1]

Task 4: "Implement API endpoints"
  assignee: backend-agent
  depends_on: [Task 2, Task 3]

Task 5: "Build frontend components"
  assignee: frontend-agent
  depends_on: [Task 2]

Task 6: "Cross-file contract verification"
  assignee: review-agent
  depends_on: [Task 4, Task 5]

Task 7: "End-to-end integration test"
  assignee: lead
  depends_on: [Task 6]
```

### Rules

1. **Schema Document has no dependencies** — it's always Task 1
2. **Contract tasks depend on schema** — backend can't publish API contract without knowing field names
3. **Implementation tasks depend on contracts** — no building until interfaces are agreed
4. **Review tasks depend on ALL implementation** — can't review what doesn't exist yet
5. **Lead E2E depends on review** — final gate

### Lead Role with Dependencies

The lead shifts from **manual sequencer** to **monitor + unblocking agent**:
- Monitor task completion notifications
- Verify contracts when they're published (the lead is still the relay)
- Intervene only when: tasks are stuck, contracts need revision, or agents conflict
- Forward verified contracts to downstream agents via `SendMessage`

The contract-first principle still applies — dependencies enforce the ORDER, but the lead still verifies QUALITY.
