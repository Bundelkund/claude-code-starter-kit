# Validation Checklists

## Agent Validation

Before any agent reports "done", they must validate their work. When analyzing the plan, identify what validation each agent should run:

**Database agent** validates:
- Schema creates without errors
- CRUD operations work (create, read, update, delete)
- Foreign keys and cascades behave correctly
- Indexes exist for common queries

**Backend agent** validates:
- Server starts without errors
- All API endpoints respond correctly
- Request/response formats match the spec
- Error cases return proper status codes
- SSE streaming works (if applicable)
- **Linter passes** (`ruff check .` for Python, `eslint .` for Node) — catches missing exception chains, unused args, and import issues that tests miss

**Frontend agent** validates:
- TypeScript compiles (`tsc --noEmit`)
- **Build succeeds (`npm run build`)** — MANDATORY, not optional. This catches PostCSS, type conflicts, and config issues that `npm test` misses
- Dev server starts
- Components render without console errors

**QA agent** validates (in addition to tests):
- Build/compile passes (MANDATORY — tests can pass while build fails)
- **Required Files Checklist** (see below)
- **Cross-File Contract Check** (see below)

---

## Required Files Checklist (Negative Validation)

> **Lesson learned:** Agents check what IS there, not what's MISSING. This checklist catches absent standard files.

After all agents complete, the QA agent (or lead) MUST verify required files exist for the given stack. Check for MISSING files, not just broken ones.

**Next.js + Tailwind:**
- `postcss.config.js` (or `.mjs`/`.cjs`) — without this, Tailwind CSS is not compiled
- `tailwind.config.ts` (or `.js`) — without this, no utility classes
- `app/globals.css` with `@tailwind` directives
- `app/error.tsx` — Error Boundary
- `app/loading.tsx` — Loading state
- `middleware.ts` — if API routes exist, auth middleware is expected

**Python (FastAPI/Django):**
- `requirements.txt` or `pyproject.toml` — dependency manifest
- `alembic/` or migration files — if database is used
- `.env.example` — documents required environment variables
- `Dockerfile` — if containerized deployment

**Node.js Backend (Express/Fastify):**
- `tsconfig.json` — if TypeScript
- Migration files — if database is used
- Health check endpoint — for deployment readiness

**Any stack:**
- `.env.example` — documents required environment variables
- `README.md` with setup instructions
- Error handling at the boundary layer (middleware, error handler, error boundary)

---

## Cross-File Contract Check

> **Lesson learned:** Each agent works in their silo. Nobody validates the interfaces between silos. This check catches mismatches.

Before reporting done, QA agent MUST verify:

1. **Interface contract match:** For every call between layers (frontend->backend, backend->database, service->service), verify the request/response shapes match on BOTH sides. Do NOT trust tests alone — compare the actual calling code with the actual receiving code.
   - **Data flow through transformations:** Trace data from input model -> processing -> storage query. If a DB query expects `$sectionAboutUs` but the input model (`PostingInput`) has no such field, `model_dump()` will silently omit it. Check that every `$param` in a query has a matching field in the model that feeds it.

2. **Type/schema consistency:** If a type or schema is defined in a shared location, verify ALL consumers use the SAME shape. Three different shapes for the same entity across three files = bug.

3. **Config-to-usage match:** If a config defines available options (Tailwind classes, feature flags, route paths, DB columns), verify that code only references options that actually exist in the config.

4. **Test-to-implementation match:** Verify that test mock data uses the SAME shapes as the actual calling code, not just what the receiving code expects. False-positive tests (tests pass, app fails) are worse than no tests.

5. **Schema traceability (KI-006):** For every field in the frontend types, trace: Frontend type field -> API contract field -> DB column. If ANY field cannot be traced to the Schema Document, it's a schema-drift bug. Common symptom: frontend uses `profile.keywords` but DB column is `keywords_positive_tech`.

6. **Schema verification script (KI-006):** Run `verify-schema-contract.sh <SCHEMA_DOC> <SRC_DIR>` to automatically detect field names in TypeScript interfaces and Python models that don't trace to the Schema Document. Exit code 1 = mismatches found.

When spawning agents, include their validation checklist:

```
## Before Reporting Done

Run these validations and fix any failures:
1. [specific validation command]
2. [specific validation command]
3. [manual check if needed]

Do NOT report done until all validations pass.
```

---

## Hook-Enforced Validation (Automatic)

> These hooks run automatically when Agent Teams are active. No manual invocation needed.

**`TaskCompleted` hook** (`team_task_completed_hook.py`):
Runs when any teammate marks a task as complete. Rejects completion (exit code 2) if:
- No code blocks, commits, or file operations found (for implementation tasks)
- No build/compile command was run
- Unresolved errors in output
- Remaining work flagged (TODO/FIXME)
- Warns (but allows) if Schema Document not referenced

**`TeammateIdle` hook** (`team_idle_hook.py`):
Runs when a teammate is about to go idle. Keeps them working (exit code 2) if:
- Teammate has in-progress or pending tasks
- Last output suspiciously short for implementation work
- Unresolved errors in last output

These hooks enforce the "Verify Before Done" rule deterministically — agents can't skip validation.

---

## Lead Validation (End-to-End)

After ALL agents return control to you, run end-to-end validation yourself. This catches integration issues that individual agents can't see.

**Your validation checklist:**

1. **Can the system start?**
   - Start all services (database, backend, frontend)
   - No startup errors

2. **Does the happy path work?**
   - Walk through the primary user flow
   - Each step produces expected results

3. **Do integrations connect?**
   - Frontend successfully calls backend
   - Backend successfully queries database
   - Data flows correctly through all layers

4. **Are edge cases handled?**
   - Empty states render correctly
   - Error states display user-friendly messages
   - Loading states appear during async operations

5. **Cross-file contract validation?**
   - CSS classes used in components exist in Tailwind config
   - Hook fetch payloads match API route expected types
   - Test mock shapes match actual frontend shapes
   - Required stack files exist (see Required Files Checklist)

If validation fails:
- Identify which agent's domain contains the bug
- Re-spawn that agent with the specific issue
- Re-run validation after fix

---

## Validation in the Plan

Good plans include a **Validation** section with specific commands for each layer. When reading the plan:

1. Look for a Validation section
2. If present, use those exact commands when instructing agents
3. If absent, derive validation steps from the Acceptance Criteria

Example plan validation section:
```markdown
## Validation

### Database Validation
[specific commands to test schema and queries]

### Backend Validation
[specific commands to test API endpoints]

### Frontend Validation
[specific commands to test build and UI]

### End-to-End Validation
[full flow to run after integration]
```
