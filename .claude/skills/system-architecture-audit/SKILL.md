---
name: system-architecture-audit
version: 2.0.0
description: Audit system architecture for responsibility distribution, async patterns, and frontend/backend boundaries.
triggers:
  - system audit
  - architecture audit
  - system architecture
  - responsibility audit
  - boundary check
allowed-tools:
  - Read
  - Grep
  - Glob
  - Bash(git:*)
  - Task
---

# Skill: System Architecture Audit

## Purpose

Audit the distribution of responsibilities across system components — frontend, backend, database, workers, external APIs. Identify misplaced logic, missing failure handling, unclear ownership, and violated boundaries.

> READ-ONLY audit skill. Produces a report. Never auto-modifies code or files.

**Core question:** "Who is responsible for what — and is that the right distribution?"

---

## Activation

Triggered when the user says: `system audit`, `architecture audit`, `system architecture`, `responsibility audit`, `boundary check`

**Scope setup**: Identify the system components before auditing:
1. Read `README.md` or equivalent for system overview
2. Check for architecture documentation (`docs/architecture.md`, `ARCHITECTURE.md`, etc.)
3. List top-level directories to map component boundaries
4. If multi-repo: clarify which repos are in scope

---

## Severity Framework

| Severity | Definition | Examples |
|----------|------------|---------|
| CRITICAL | Data loss possible, security gap, race conditions | Unprotected writes, no retry on financial ops |
| WARNING | Scaling problem, UX degradation, tech debt accumulation | Business logic in frontend, missing timeouts |
| INFO | Best practice deviation, optimization potential | Minor boundary leakage, undocumented endpoint |

All CRITICAL findings block completion. User must acknowledge before proceeding.

---

## Execution: 7 Audit Dimensions

### Dimension 1: Responsibility Distribution

**Core questions:**
- Who creates database records? (Should be: backend only)
- Who orchestrates multi-step operations? (Should be: backend or dedicated orchestrator)
- Who owns business rules? (Should be: backend service layer)
- Are responsibilities clearly assigned or scattered across layers?

**Check patterns:**
```bash
# Frontend making direct DB calls (Supabase client, Firebase, etc.)
grep -r "supabase\|firestore\|prisma\|sequelize" src/components/ src/pages/ src/app/ --include="*.ts" --include="*.tsx" -l 2>/dev/null

# Business logic keywords in frontend
grep -r "calculate\|validate\|process\|transform\|aggregate" src/components/ --include="*.ts" --include="*.tsx" -l 2>/dev/null
```

**Responsibility matrix to build:**

| Operation | Should Own | Actually Owns | Match? |
|-----------|------------|---------------|--------|
| User auth | Backend | ? | ? |
| Data validation | Both (UX: FE, Security: BE) | ? | ? |
| Business calculations | Backend | ? | ? |
| State management | Frontend | ? | ? |
| DB writes | Backend | ? | ? |
| DB reads | Flexible (with RLS) | ? | ? |

---

### Dimension 2: Timeout and Failure Handling

**Core questions:**
- What happens at 60+ seconds? Does the user see a spinner forever?
- Are there zombie records — DB records created but never completed?
- Is there retry logic for transient failures?
- Are failures surfaced to the user or silently swallowed?

**Check patterns:**
```bash
# Missing timeout configuration
grep -r "fetch\|axios\|httpx\|requests\." --include="*.ts" --include="*.py" -l 2>/dev/null | head -20

# Timeout presence
grep -r "timeout\|AbortController\|signal" --include="*.ts" --include="*.py" -l 2>/dev/null | head -10

# Retry logic
grep -r "retry\|backoff\|attempt" --include="*.ts" --include="*.py" -l 2>/dev/null | head -10
```

**Failure scenarios to verify:**
- Network timeout: Is there a max wait? What is shown to user?
- Partial completion: If step 2 of 3 fails, is step 1 rolled back?
- External API down: Graceful degradation or crash?
- Queue full: Is backpressure handled?

**Zombie record pattern** — flag when:
1. A record is created in DB at start of operation
2. The operation can fail mid-way
3. There is no cleanup/rollback mechanism

---

### Dimension 3: State Management Location

**Core question:** Is there a single source of truth for each state transition?

**Principles:**
- Backend owns: persistent state, status transitions, business state
- Frontend owns: UI state (loading spinners, open/closed modals, form values)
- Violation: Frontend caching backend state and making decisions based on cached values

**Check patterns:**
```bash
# Multiple status sources
grep -r "status\|state" --include="*.ts" --include="*.tsx" -l 2>/dev/null | head -20

# Frontend-side status decisions
grep -r "if.*status.*==\|switch.*status" src/components/ src/pages/ --include="*.tsx" --include="*.ts" 2>/dev/null | head -10
```

**State machine integrity:**
- Are all valid status transitions documented?
- Can invalid transitions occur (e.g., `completed` → `pending`)?
- Who enforces transition guards — frontend, backend, or database constraints?

---

### Dimension 4: API Contract Symmetry

**Core question:** Are request/response/notification shapes fully documented and symmetric?

**Request/Response balance:**
- Every endpoint should have documented request schema AND response schema
- Error response shapes should be consistent across all endpoints
- Success and error should use the same envelope format

**Real-time events (SSE/WebSocket):**
- Are all event types enumerated?
- Is the payload shape documented for each event?
- Is there a protocol for connection loss and reconnection?

**Check patterns:**
```bash
# Find API route definitions
grep -r "router\.\|app\.get\|app\.post\|@app\.route\|@router\." --include="*.ts" --include="*.py" -l 2>/dev/null

# Find type definitions
find . -name "*.d.ts" -o -name "types.ts" -o -name "schemas.py" 2>/dev/null | head -20
```

**Asymmetry red flags:**
- Endpoint returns fields not in the documented response schema
- Client expects fields that the server sometimes omits
- Error codes are undocumented or inconsistent
- SSE event names in frontend don't match server emission names

---

### Dimension 5: Data Flow Direction

**Principle:** Frontend should primarily READ data; backend should primarily WRITE data and enforce business rules.

**Acceptable frontend writes:**
- Direct DB writes with proper Row Level Security (RLS) or equivalent ACL
- Writes that are purely user-preference (theme, layout settings)
- Operations where the backend is stateless and the client is trusted (e.g., local-first apps)

**Violations to flag:**
- Frontend writing business-critical records without backend validation
- Frontend aggregating data from multiple sources and writing the result
- Frontend calling multiple endpoints in sequence to complete one business operation (orchestration belongs in backend)

**Check:**
```bash
# Frontend HTTP mutations
grep -r "\.post\|\.put\|\.patch\|\.delete\|method.*POST\|method.*PUT" src/components/ src/pages/ --include="*.ts" --include="*.tsx" 2>/dev/null | head -20
```

---

### Dimension 6: Validation Boundaries

**Two-layer model:**
- **Frontend validation** — for UX (immediate feedback, reduce round trips). Should NOT be the security boundary.
- **Backend validation** — for security and data integrity (trust boundary). Must never be skipped.

**Violations to flag:**
- Validation exists only in frontend (backend trusts all input)
- Validation exists only in backend (frontend has no UX feedback)
- Validation logic is duplicated but inconsistent between layers

**Check patterns:**
```bash
# Frontend validation presence
grep -r "zod\|yup\|joi\|validate\|required\|minLength" src/components/ src/forms/ --include="*.ts" --include="*.tsx" -l 2>/dev/null

# Backend validation presence
grep -r "pydantic\|zod\|class-validator\|validate\|schema" src/ app/ --include="*.py" --include="*.ts" -l 2>/dev/null
```

**Schema consistency check:** If the same entity is validated on both layers, are the rules consistent? (e.g., max length 100 on frontend but no max on backend)

---

### Dimension 7: Configuration and Code

#### Sub-dimension 7a: Config Source Consistency

**Core question:** Are there multiple config sources that could contradict each other?

- Single setting should have exactly one source of truth
- Config priority order should be explicit and documented (e.g., env var > config file > default)
- Flag: Same setting name in `.env`, `config.json`, and `settings.py` with potentially different values

**Check:**
```bash
find . -name ".env*" -o -name "config.json" -o -name "config.yaml" -o -name "settings.py" -o -name "settings.ts" 2>/dev/null | grep -v node_modules
```

#### Sub-dimension 7b: External Reference Validity

**Core question:** Are referenced external resources still valid and not end-of-life?

- Docker base images: are they pinned to a specific version? Are those versions still maintained?
- AI model IDs: are referenced model identifiers still available? (Models get deprecated)
- npm/pip packages: are pinned versions still supported?
- API versions: is the referenced API version still active?

**Check:**
```bash
# Docker image references
grep -r "FROM " --include="Dockerfile*" 2>/dev/null | grep -v "#"

# Model ID references (AI apps)
grep -r "gpt-\|claude-\|gemini-\|model.*=\|MODEL" --include="*.ts" --include="*.py" -l 2>/dev/null | head -10
```

#### Sub-dimension 7c: Migration Completeness

**Core question:** Was a new system or pattern introduced but old code paths are still active?

Indicators of incomplete migration:
- Two authentication systems both partially active
- Old API version routes still registered alongside new ones
- Feature flag used during migration but never cleaned up
- Comments like "TODO: remove after migration" that are >90 days old

**Check:**
```bash
# Stale TODOs
git log --all --oneline --grep="TODO\|FIXME\|HACK\|remove after" --before="90 days ago" 2>/dev/null | head -10
grep -r "TODO.*migrate\|FIXME.*old\|remove.*after\|legacy" --include="*.ts" --include="*.py" 2>/dev/null | head -20
```

---

## Quality Gates

| Metric | Pass | Warn | Fail |
|--------|------|------|------|
| Frontend DB writes | 0 | 1-3 (with RLS) | >3 or without RLS |
| Max sync operation timeout | <10s | 10-30s | >30s without retry |
| Business logic in frontend | 0 | 1-2 helpers | Core logic |
| Undocumented API endpoints | 0 | 1-2 | >2 |
| Config sources per setting | 1 | 2 (with priority order) | >2 or conflicting |
| Zombie record patterns | 0 | - | any |
| Missing backend validation | 0 | - | any |
| Inconsistent error envelopes | 0 | 1-2 endpoints | >2 endpoints |

---

## Output Format

```markdown
# System Architecture Audit — [System Name] — [Date]

## System Map
[List of components identified and their roles]

## Executive Summary
[2-3 sentences on overall responsibility distribution health]

## Quality Gate Results
| Metric | Value | Status |
|--------|-------|--------|

## Findings by Dimension

### Dimension 1: Responsibility Distribution
**Status**: PASS / WARN / CRITICAL
[Findings with file references]

### Dimension 2: Timeout and Failure Handling
[...]

### Dimension 3: State Management Location
[...]

### Dimension 4: API Contract Symmetry
[...]

### Dimension 5: Data Flow Direction
[...]

### Dimension 6: Validation Boundaries
[...]

### Dimension 7: Configuration and Code
**7a**: [Config consistency findings]
**7b**: [External reference validity]
**7c**: [Migration completeness]

## Prioritized Action Plan

### CRITICAL — Address Before Next Release
[Findings with specific file:line references and recommended fixes]

### WARNING — Address This Sprint
[Findings]

### INFO — Backlog
[Findings]

## Known Issues Feed
[Systemic findings — only added to known-issues.md on explicit user confirmation]
```

---

## Positioning vs Other Audit Skills

| Skill | Focus |
|-------|-------|
| `deep-review` | What changed (diff-based, PR-level) |
| `cto-architect-review` | Repository structure, file organization, waste patterns |
| `system-architecture-audit` | System components, frontend/backend boundaries, runtime behavior |
| `design-principles-audit` | Module/class design, SOLID principles, coupling/cohesion |

Use this skill when the question is "are responsibilities in the right place?" — not "is the code well-structured?" (that is `design-principles-audit`).
