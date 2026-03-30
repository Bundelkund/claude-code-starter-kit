---
name: deep-review
description: Entropy-reducing code review with 9 parallel subagents. Each layer reviews through isolated lens with fresh context. Runs git diff automatically. Triage skips irrelevant layers. Supports interactive, autofix, and report-only modes. Action classification per finding (safe_auto / gated_auto / manual). Use for PRs, complex features, before merge. Trigger "deep review", "pr review", "thorough review", "9-layer review".
allowed-tools: Read, Grep, Glob, Bash(git:*), Task
---

# Deep Review - Entropy-Reducing Code Analysis

Multi-agent code review framework based on [vhpoet/.agents](https://github.com/vhpoet/.agents/tree/main/skills/code-review).

**Philosophy:** "If a staff engineer was designing this from scratch, knowing everything they know now — is this how they would build it?"

**Core Principle:** Simplicity over additive fixes. Favor deletion and consolidation over complexity.

---

## When to Use

| Scenario | Use `/deep-review` |
|----------|--------------------|
| PR before merge | ✓ |
| Complex feature | ✓ |
| Security-sensitive code | ✓ |
| Architecture changes | ✓ |

---

## Mode Detection

Parse mode from ARGUMENTS when the skill is invoked.

| Mode | Trigger | Behavior |
|------|---------|----------|
| **Interactive** (default) | `/deep-review` | Current behavior — review, present findings, ask user before writing tasks |
| **Autofix** | `/deep-review mode:autofix` | No user interaction. Apply only `safe_auto` findings via review-fixer skill, write summary, stop. |
| **Report-only** | `/deep-review mode:report-only` | Read-only. No edits, no tasks, no commits. Output findings only. |

**Parsing rule:** Check ARGUMENTS for `mode:autofix` or `mode:report-only`. If absent, default to Interactive.

---

## The 9 Review Layers

Each subagent gets fresh context, runs its own analysis, and reviews through only its assigned lens.

### Confidence Scoring (per Finding)

> **Inspired by**: Anthropic's code-reviewer agent (feature-dev plugin). Reduces noise by filtering low-confidence findings.

Rate each potential issue on a confidence scale from 0-100:

| Score | Meaning | Action |
|-------|---------|--------|
| 0-25 | Likely false positive, pre-existing, or stylistic without guideline backing | **SUPPRESS** — do not report |
| 26-50 | Real but minor, rarely hit in practice, nitpick | **SUPPRESS** — do not report |
| 51-79 | Likely real, but not verified or low practical impact | **SUPPRESS** — do not report |
| 80-100 | Verified real issue, will be hit in practice, directly impacts functionality or violates documented guidelines | **REPORT** |

**Threshold: Only report findings with confidence >= 80.**

**How to determine confidence:**
- Did you READ the actual code (not just the diff)? +20 if yes
- Does the issue violate a documented rule (CLAUDE.md, eslint, tsconfig)? +20 if yes
- Can you trace the exact failure path (input → bug → output)? +20 if yes
- Is the issue in code that runs in production (not dead code)? +20 if yes
- Have you checked for mitigating code elsewhere (guards, validators, tests)? +20 if yes

**Each subagent must include confidence score per finding in their output.**

### Action Classification (per Finding)

Every finding with confidence >= 80 is classified into one of three buckets:

| Classification | Criteria | Action |
|---|---|---|
| `safe_auto` | Typos, missing imports, obvious null-checks, stale docstrings, unused imports | Auto-fix via review-fixer (no user approval) |
| `gated_auto` | Logic fixes with clear correct alternative, test additions | Fix proposed, user approves batch |
| `manual` | Architecture decisions, design changes, new abstractions | Report only |

**Mode-specific behavior:**
- **Interactive**: Present all findings. After presenting, ask: "Auto-fix N `safe_auto` findings? (yes/no)"
- **Autofix**: Apply `safe_auto` immediately via review-fixer skill. Skip `gated_auto` and `manual` (report them only).
- **Report-only**: Classify findings but take no action on any classification.

### Pre-Analysis Layer (Always Run First)

#### Layer 0: Known Antipatterns Scanner
**Focus:** Grep for patterns from `known-issues.md` with status `open` or `partially fixed`. Highest signal, zero false positives.

### High-Impact Layers (Always Run)

#### Layer 1: Architecture & Boundaries
**Focus:** Structural soundness, system trajectory, module boundaries

#### Layer 2: Data Flow & Contracts
**Focus:** Module communication, API contracts, encapsulation, **cross-file contract validation**

**Cross-File Checks (MANDATORY):**
- For every call between layers (frontend→backend, backend→DB, service→service): does the request/response shape match on BOTH sides?
- For every shared type/schema: do ALL consumers (routes, hooks, tests, ORM models) use the SAME shape?
- For every config-defined option (CSS classes, feature flags, routes, DB columns): does code only reference options that actually exist?
- For every test mock: does the mock shape match what the actual calling code sends, not just what the receiving code expects?

> **Lesson (flipped-frontend 2026-02-25):** Silo-validation misses interface bugs. Each file looks correct in isolation, but the interfaces between them crash at runtime. Tests that mock the correct API shape but don't match the actual frontend shape are false positives.

**Docstring-Contract Checks (MANDATORY for Python):**
- For every function where the signature changed in the diff: does the docstring Args section still match?
- Parameter renamed? → Docstring must update
- Parameter added/removed? → Docstring must update
- Return type changed? → Docstring must update

> **Lesson (jobhunt 2026-03-05):** `create_librarian_task(cv_context)` had docstring `user_id: User ID` after parameter rename. Stale docstrings mislead both humans and AI code assistants.

#### Layer 3: Testability
**Focus:** Structural capacity for verification

#### Layer 4: Security & Trust Boundaries
**Focus:** Authentication, authorization, data integrity

### Medium-Impact Layers (Run if Relevant)

#### Layer 5: Correctness & Safety
**Focus:** Logic, edge cases, resource management

**LLM Prompt Syntax Checks (MANDATORY for CrewAI/LangChain projects):**
- JSON examples inside prompt strings: validate syntax (trailing commas, missing brackets, unquoted keys)
- YAML examples inside prompt strings: validate indentation consistency
- Output format templates: does the example match the `expected_output` description?

> **Lesson (jobhunt 2026-03-05):** Reviewer prompt contained `"cover_letter_ok": true,}` (trailing comma). LLMs reproduce template syntax, so invalid examples → invalid outputs → parsing failures downstream.

#### Layer 6: Test Coverage
**Focus:** Missing tests, error scenarios, **test/implementation divergence**

**Must check:** Do test mocks match actual runtime data? A test that passes with shape A while the app sends shape B is a false positive.

**Coverage gap action:** If this layer finds significant untested code paths (especially in changed files), note in findings: "Consider running `test-writer` to generate tests for: {file list}". This is advisory — the test-writer skill generates the actual test files.

#### Layer 7: Performance & Efficiency
**Focus:** Algorithmic complexity, infrastructure cost

### Lower-Impact Layers (Run if Time Permits)

#### Layer 8: Observability & Operability
**Focus:** Production diagnostics, graceful degradation

**Silent Fallback Check (MANDATORY):**
- For every `x or default`, `x if x else default`, `.get("key", fallback)` pattern in error/output handling: is there a `logger.warning` when the fallback activates?
- A fallback that fires without logging is a production blind spot — it works until it doesn't, and you have no trace to debug it

> **Lesson (jobhunt 2026-03-06):** `review_output.json_dict or {}` silently fell back to empty dict when structured output failed. Score defaulted to 7.0, decision to "NEEDS_REVISION" — no log, no alert. The pipeline "worked" but produced wrong results with no way to detect it.

#### Layer 9: Code Hygiene
**Focus:** Dead code, duplication, naming clarity, incomplete migrations

**Migration Completeness Check (MANDATORY when diff introduces new config/pattern system):**
- If the diff adds a new Factory, Config file, or Wrapper: search for old direct calls that bypass it
- Check not just whether old code exists, but whether it's **reachable** (via fallbacks, try/except chains, conditional imports)
- A fallback `except: legacy_system()` counts as an active old path, not dead code

> **Lesson (jobhunt 2026-03-02):** `llm_factory.py` was added but `structured_scouts.py` still called `Anthropic()` directly. The diff looked clean — the problem was in the files that DIDN'T change.

---

## Triage Matrix

| Change Type | Skip Layers |
|-------------|-------------|
| Pure styling (CSS) | 4, 5, 7 |
| Documentation | 1-8 |
| Test files | 1, 4, 7 |
| Config changes | 3, 6, 9 |
| Refactor (no behavior) | 4, 5 |

---

## Execution Flow

### Step 1: Get the Diff
```bash
git diff --name-only HEAD~1
git diff HEAD~1
```

### Step 2: Triage
Determine which layers apply based on changed files.

### Step 3: Run Subagents (Parallel)

**Step 3a — Spawn all applicable layers simultaneously** as parallel Explore agents. Do not wait for one layer to finish before starting the next. Layer 0 (Known Antipatterns) must still read `known-issues.md` first, but its grep execution runs in parallel with the other layers.

**Step 3b — Merge and deduplicate results** after all agents complete.

#### Dedup Rules

| Case | Rule |
|------|------|
| Same `file:line` + same issue type found by 2+ layers | Merge into one finding. Keep the higher confidence score. Note both layer sources: `(Layer 2, Layer 5)`. |
| Same file + related issue (e.g., Layer 2 "contract mismatch" + Layer 5 "null safety on same field") | Merge as **compound finding**. Combine descriptions. Confidence = max of the two. |
| Different files, same pattern (e.g., missing null-check in 3 files) | Keep separate findings but tag each as `systemic`. |

**Step 3c — Apply action classification** to each merged finding (see Action Classification above). Tag every finding >= 80 confidence with its `safe_auto` / `gated_auto` / `manual` label before aggregation output.

### Step 4: Aggregate Results

```markdown
# Deep Review: [Branch Name]

## Summary
| Layer | Status | Issues |
|-------|--------|--------|
| Known Antipatterns | PASS | 0 matches from known-issues.md |
| Architecture | PASS | - |
| Security | FAIL | 2 critical |

## Scope Declaration (if spec/tasks.yaml has files[])
**Task**: [Task ID] - [Title]
**Declared scope**: [files from spec or tasks.yaml]
**Actual changes**: [files from git diff]
**Out-of-scope changes**: [list with warning or "none"]

## AC-Contract Status (if acceptance-criteria.yaml exists)
| AC-ID | Priority | Verdict | Evidence |
|-------|----------|---------|----------|
| AC-001 | MUST | PASS | [evidence] |
| AC-002 | MUST | FAIL | [evidence] |
| AC-003 | SHOULD | SKIP | [reason] |
**Result**: BLOCKED (AC-002 MUST not met) / APPROVED

## Critical Issues (Must Fix)
[Details with line references and confidence scores]
| # | Issue | File:Line | Confidence | Layer |
|---|-------|-----------|------------|-------|

## Warnings (Should Fix)
[Details with confidence scores — all >=80]

## Staff Engineer Question
> "Is this how they would build it?"
Answer: [Yes/Mostly/No]
```

---

## Negative Checks (What's MISSING?)

> **Lesson (flipped-frontend 2026-02-25):** Reviews check what IS there, not what's MISSING. A missing `postcss.config.js` broke the entire UI but no review layer caught it.

Identify the project's stack and verify standard files exist. Examples:

**Frontend (Next.js + Tailwind):** `postcss.config.js`, `tailwind.config.*`, `globals.css` with directives, `error.tsx`, `loading.tsx`, `middleware.ts`

**Backend (Python):** `requirements.txt`/`pyproject.toml`, migration files, health endpoint, error handler middleware

**Backend (Node.js):** `tsconfig.json`, migration files, health endpoint, error handler

**Any stack:**
- Error handling at boundary layer (middleware, error boundary, exception handler)
- Build/compile config that matches the runtime (e.g., PostCSS for Tailwind, tsconfig for TS)
- Auth middleware if API routes exist
- `.env.example` if env vars are used

---

## Review-to-Task Pipeline

> **Lesson:** Deep Review v1 (2026-02-23) found W1 (Type Mismatch) and W3 (Deprecated API), but neither was ever fixed because no tasks were created.

**After every Deep Review — present findings to the user first.**

The skill outputs a ready-to-copy task block for each finding >= WARNING. Tasks are **NOT written automatically** — the user decides which findings to accept and when to add them to `tasks.yaml`.

**Step 1 — Output a task proposal block per finding:**

```yaml
# Proposed task — copy to tasks.yaml after human review
- id: fix-story-type-mismatch
  title: "Fix triple type mismatch on story field (W1)"
  source: deep-review-2026-02-25
  severity: HIGH
  status: todo
  blocked: deploy
```

**Step 2 — Ask the user:**
> "Review complete. X critical, Y warnings found. Should I add these tasks to `tasks.yaml`? (yes / select / skip)"

**Step 3 — Only write to `tasks.yaml` on explicit user confirmation.**

If a previous review exists: note which findings are STILL OPEN and suggest escalating severity — but again, do not escalate automatically.

---

## Known Issues Feed

After presenting review results and task proposals, also check for systemic patterns:

**What to extract**:
- CRITICAL findings (layer status = FAIL)
- WARNING findings that appeared in 2+ consecutive reviews

**Dedup**: Read `.claude/known-issues.md`, check H2 titles for existing entries.

**Present alongside task proposals**:
> "Additionally, N findings look like recurring systemic issues. Add to known-issues.md?"
> - KI-NNN: [Title] (source: deep-review) — NEW

**Only write on explicit user confirmation.**

---

## Layer 0: Known Antipatterns Scanner (Always Run First)

> **Origin (WonderApply Session 7, KI-009):** `maybe_single()` and `.upsert().select()` were broken in supabase-py v2.28.2. Fixed in 2 files, but 5+ other files had the same patterns. A scanner reading `known-issues.md` would have flagged all instances immediately.

**Philosophy:** Once a bug pattern is discovered and documented in `known-issues.md`, it should NEVER be missed again in any future review. This layer turns known issues into automated grep patterns.

**Execution (runs BEFORE all other layers):**

1. Read `.claude/known-issues.md`
2. For each entry with status `open` or `open (partially fixed)`:
   - Extract the **Prevention** field — it describes the antipattern
   - Extract the **Affected Files** field — known locations
   - Derive grep patterns from the **Root Cause** description
3. Grep the target codebase for each pattern
4. Report all matches as findings with confidence 95 (verified pattern from production incident)

**Pattern extraction rules:**

| Known Issue Field | Grep Pattern |
|-------------------|-------------|
| `maybe_single()` returns None | `\.maybe_single\(` |
| `.upsert().select()` chaining broken | `\.upsert\(.*\)\.select\(` |
| `on_conflict` without UNIQUE index | `on_conflict\s*=` (then verify UNIQUE exists) |
| CWD .env leaks | `load_dotenv\(\)` without explicit path |
| Hook name collision | Duplicate function names across hook files |

**Output format:**

```markdown
### Layer 0: Known Antipatterns

| KI-ID | Pattern | Files Found | Status |
|-------|---------|-------------|--------|
| KI-009 | `.maybe_single()` | 5 files (forge_service.py, repository.py, ...) | FAIL — 5 unpatched instances |
| KI-009 | `.upsert().select()` | 0 files | PASS — all instances fixed |
| KI-002 | `load_dotenv()` without path | 0 files | PASS |
```

**Why Layer 0 (not Layer 10)?** This layer must run first because:
- It has the highest signal-to-noise ratio (100% verified patterns from production incidents)
- It's fast (pure grep, no LLM reasoning needed)
- Results inform other layers (e.g., if KI-009 matches are found, Layer 5 should check for related null-safety issues)

**Confidence scoring:** All Known Antipattern findings get confidence 95 by default. They are verified production bugs, not theoretical concerns.

---

## Anti-Patterns to Flag

1. **Additive fixes** - Adding workarounds instead of fixing root cause
2. **Premature abstraction** - Interfaces with single implementations
3. **Dead feature flags** - Flags always true/false
4. **Import hoarding** - Unused imports kept "just in case"
5. **Comment archaeology** - Comments explaining removed code
6. **Zombie migration** - New system introduced (Factory, Config, SDK) but old code paths still actively called via fallbacks, try/except chains, or direct imports that bypass the new system. Not dead code — reachable and causing runtime issues.
7. **Silent fallback** - `x or default` / `.get(key, fallback)` in output parsing without logging. Masks failures as "working" with wrong data. Especially dangerous after migration from manual parsing to structured output.

---

## Related

- `cto-architect-review` - Full codebase audit
