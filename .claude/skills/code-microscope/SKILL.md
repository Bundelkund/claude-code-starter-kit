---
name: code-microscope
description: Line-level code quality analysis with 9 dimensions. Checks variable naming, error handling completeness, standards compliance, control flow correctness, data flow tracing, execution edge cases, output duplication (DRY), library usage (NIH detection), and LSP/static analysis integration. Complements deep-review (diff-level) and design-principles-audit (module-level) by going deeper into individual files and functions. Covers linting, refactoring recommendations. Use when user says "code microscope", "code quality", "check this function", "naming review", "error handling check", "lint check", "code analysis", "microscope", "Zeile fuer Zeile", "line by line", "function review", "linting", "refactoring", or wants detailed code-level analysis beyond architecture.
allowed-tools: Read, Grep, Glob, Bash(tsc:*), Bash(npx:*), Bash(pyright:*), Bash(eslint:*), Bash(python:*), Bash(git:*), Task
---

# Code Microscope - Line-Level Code Quality Analysis

**Philosophy:** Architecture reviews catch structural problems. Code microscope catches the bugs that live inside correct-looking structures.

**Core Principle:** A function that passes design review can still have wrong variable names, swallowed errors, reinvented wheels, and off-by-one bugs. This skill finds those.

---

## When to Use

| Scenario | Use This | Use Instead |
|----------|----------|-------------|
| Single file/function deep-dive | ✓ | |
| Variable naming consistency check | ✓ | |
| Error handling audit | ✓ | |
| "Does this code actually work correctly?" | ✓ | |
| PR before merge (full diff) | | `/deep-review` |
| Module boundaries, SOLID | | `/design-principles-audit` |
| Repo structure, waste | | `/cto-architect-review` |
| System boundaries, responsibility | | `/system-architecture-audit` |

---

## Complementarity Map

```
cto-architect-review     → Repo level (folders, structure, waste)
system-architecture-audit → System level (boundaries, responsibilities)
design-principles-audit  → Module level (SOLID, coupling, cohesion)
deep-review              → Diff level (PR changes across 9 layers)
code-microscope          → Line level (inside functions, variable by variable) ← THIS
```

---

## The 9 Dimensions

### Confidence Scoring (per Finding)

> Aligned with `/deep-review` confidence framework. Only high-confidence findings are reported.

**Threshold: Only report findings with confidence ≥ 80.**

| Score | Meaning | Action |
|-------|---------|--------|
| 0-79 | Not verified, might be false positive, stylistic preference | **SUPPRESS** |
| 80-100 | Verified: traced code path, checked for mitigations, confirmed real impact | **REPORT** |

**Per-dimension application:**
- Dim 1 (Naming): Only flag if name actively misleads (≥80), not just "could be better"
- Dim 2 (Errors): Only flag if error path is reachable and unhandled (≥80)
- Dim 3 (Standards): Only flag if project config/docs explicitly require it (≥80)
- Dim 4-6 (Logic): Only flag if you can trace the exact failure scenario (≥80)
- Dim 7 (DRY): Only flag if change-in-one-requires-change-in-other (≥80)
- Dim 8 (NIH): Only flag if library is ALREADY installed (≥80)
- Dim 9 (LSP): Compiler errors are always ≥80, warnings need verification

### Input: What to Analyze

Accept one of:
- **File path(s)**: Analyze specific files
- **Function/class name**: Find and analyze specific code
- **Directory**: Analyze all source files (warn if >20 files, suggest narrowing scope)
- **Git diff**: Analyze only changed functions in the diff

### Dimension 1: Variable & Naming Quality
**Focus:** Are names semantically correct, consistent, and language-idiomatic?

**Checks:**
- Does the variable name describe what it **holds**, not what it **does**? (`userData` not `fetchUser` for a variable)
- Are boolean names questions? (`isValid`, `hasPermission`, `canEdit` — not `valid`, `permission`, `edit`)
- Consistent naming convention within file? (no mixing `camelCase` and `snake_case` within same language)
- Abbreviations: are they project-standard or ad-hoc? (`cfg` OK if used everywhere, bad if only here)
- Shadowing: does an inner variable shadow an outer one with a different meaning?
- Single-letter variables: only acceptable in loops (`i`, `j`) or lambdas (`x => x.id`)
- Function names: do they match return type? (`getUser` should return a user, not a boolean)
- Parameter names: do they match the caller's perspective? (not just the implementation's)

**Language-specific:**
- **TypeScript/JavaScript**: PascalCase for types/classes, camelCase for variables/functions
- **Python**: snake_case for functions/variables, PascalCase for classes, UPPER_CASE for constants

### Dimension 2: Error Handling Completeness
**Focus:** Are all failure paths explicitly handled? No swallowed errors, no missing catches.

**Checks:**
- Every `try` has a meaningful `catch` — not empty, not just `console.log(e)`
- Async functions: every `await` is in a try/catch OR the promise chain has `.catch()`
- Unhandled promise rejections: no floating promises (missing `await`, missing `.catch()`)
- API calls: what happens on 4xx? 5xx? Timeout? Network error?
- File I/O: what happens if file doesn't exist? Permission denied? Disk full?
- Database queries: what happens on connection lost? Constraint violation? Empty result?
- Error propagation: are errors re-thrown with context, or silently consumed?
- Fallback values: every `x || default` and `x ?? fallback` — is the fallback correct? Is it logged?
- Type narrowing after errors: does code continue with potentially `undefined` values after a catch?

**Anti-patterns to flag:**
- `catch(e) {}` — silent swallow
- `catch(e) { console.log(e) }` — log-and-continue without recovery
- `.catch(() => null)` — promise error converted to falsy value
- `try { ... } catch { return defaultValue }` — masks all errors as default

**SDK-specific null-return patterns (KI-009):**
- **Supabase Python**: `maybe_single().execute()` returns `None` (not empty result) on 0 rows. Any `result.data` access without `if result` guard → `AttributeError`. Grep for `maybe_single` and verify every result is guarded with `if result and result.data`.
- **Supabase Python**: `.upsert().select()` chain is invalid — `SyncQueryRequestBuilder` has no `.select()`. Must split into two calls.
- **General principle**: When an SDK method can return `None` for the entire result object (not just empty data), attribute access on the result is an unguarded null dereference. Treat these like unhandled exceptions.

### Dimension 3: Standards & Idioms Compliance
**Focus:** Does the code follow language/framework conventions and project standards?

**Checks:**
- **Language idioms**: Is the code written the way experienced developers write it?
  - Python: list comprehensions vs manual loops, `with` for resources, f-strings vs concatenation
  - TypeScript: optional chaining, nullish coalescing, proper type narrowing
  - React: hooks rules, key props, effect cleanup, controlled vs uncontrolled
- **Framework conventions**: Does it follow the framework's recommended patterns?
  - Next.js: server/client components, data fetching patterns, route handlers
  - FastAPI: dependency injection, Pydantic models, response models
  - Express: middleware ordering, error middleware signature
- **Project-local standards**: Check for `.eslintrc`, `tsconfig.json`, `pyproject.toml`, `.editorconfig`
  - If these configs exist, verify code follows them
  - Flag deviations from project-defined rules

### Dimension 4: Top-Down Control Flow
**Focus:** Is the logic correct from entry point to exit? Are all branches reachable and correct?

**Checks:**
- Unreachable code after `return`, `throw`, `break`, `continue`
- Conditional logic: are all branches correct? Missing `else`? Wrong operator (`&&` vs `||`)?
- Early returns: do guard clauses cover all invalid states?
- Switch/match: missing `default`? Missing `break`? Intentional fallthrough documented?
- Loop termination: does every loop have a guaranteed exit condition?
- Null checks: is the check before or after the potential NPE?
- Negation errors: `!isValid` when `isValid` was intended (double negation traps)
- Short-circuit evaluation: `a && b()` — is it intentional that `b()` doesn't run when `a` is falsy?

### Dimension 5: Bottom-Up Data Flow
**Focus:** Does data flow correctly through all transformations from source to consumer?

**Checks:**
- Type consistency through transformations: does `map()` output match next consumer's input?
- Shape mutations: does the data shape change between creation and usage? Are all properties available where used?
- Serialization boundaries: JSON.parse/stringify, API response → frontend model — are shapes preserved?
- Database ↔ API ↔ Frontend: do field names match across boundaries? (`snake_case` DB → `camelCase` frontend)
- Derived state: is computed/derived data always recalculated when source changes?
- Deep vs shallow copies: are mutations on copies accidentally affecting originals?
- Array/object reference sharing: do two components share the same reference when they shouldn't?

### Dimension 6: Execution Correctness
**Focus:** Will this code work correctly at runtime, including edge cases?

**Checks:**
- **Off-by-one**: Array index bounds, loop boundaries, slice/substring ranges
- **Race conditions**: Concurrent state modifications, stale closures in React, shared mutable state
- **Timing**: setTimeout/setInterval cleanup, debounce/throttle correctness, animation frame management
- **Boundary values**: Empty arrays, empty strings, zero, negative numbers, MAX_SAFE_INTEGER, NaN, Infinity
- **Unicode/encoding**: String length vs character count, emoji handling, URL encoding
- **Floating point**: Currency calculations with `0.1 + 0.2`, equality comparisons with floats
- **Null propagation**: Optional chaining stops at null — does the rest of the chain handle undefined?
- **Regex correctness**: Catastrophic backtracking, missing escapes, greedy vs lazy
- **Date/time**: Timezone handling, DST transitions, date arithmetic across month/year boundaries
- **Memory**: Unbounded caches, event listener leaks, circular references preventing GC

### Dimension 7: Output Duplication (DRY)
**Focus:** Does the code rebuild the same output multiple times instead of reusing it?

**Checks:**
- Same string/object constructed in multiple places within a function
- Same API call made multiple times when result could be cached
- Same validation logic duplicated across functions (not extracted to shared validator)
- Same error message constructed in multiple catch blocks
- Same transformation applied to same data in different code paths
- Same configuration object assembled in multiple places
- React: same computed value recalculated in multiple renders (missing `useMemo`)
- Python: same list/dict built in multiple functions with same logic

**Important:** Only flag duplication that creates maintenance risk. Two similar 2-line blocks may not warrant extraction. The threshold is: if a change in one requires changing the other, flag it.

### Dimension 8: Library Usage (NIH Detection + Unused Dependency Detection)
**Focus:** Does the code reinvent functionality that exists in already-installed dependencies? AND: Are there installed dependencies that are never imported?

**Execution:**
1. Read `package.json` (Node) or `requirements.txt`/`pyproject.toml` (Python) to know what's installed
2. For each hand-written utility function, check if an installed library provides it
3. **NEW: For each installed dependency, check if it is actually imported anywhere in the source code**

**Common NIH patterns:**
- Custom date formatting when `date-fns` or `dayjs` is installed
- Manual array grouping when `lodash/groupBy` is available
- Hand-written URL parsing when `URL` API or `urllib.parse` exists
- Custom retry logic when `tenacity` (Python) or `p-retry` (Node) is installed
- Manual JSON schema validation when `zod`, `joi`, or `pydantic` is available
- Custom HTTP client wrapper when `axios`/`httpx` is already used elsewhere
- Hand-rolled CSV parsing when `papaparse` or `csv` module is available
- Custom slugify function when `slugify` package exists

**Also check the inverse — Unused Dependency Detection:**

> **Origin (JobHunt 2026-03):** 24 unused Radix packages and `next-themes` were installed but never imported. Code-microscope ran on the project but only checked NIH (code reinventing libraries), not the opposite (libraries never used by code).

For each dependency in `package.json` or `requirements.txt`:
1. Extract the package name
2. Search for `import ... from '<package>'` or `require('<package>')` or `from <package> import` in source files
3. If 0 imports found: flag as unused dependency

**Grep-Patterns:**
```bash
# Node/TS: For each dependency, check if imported
for dep in $(jq -r '.dependencies | keys[]' package.json); do
  # Handle scoped packages (@radix-ui/react-dialog → search for @radix-ui/react-dialog)
  count=$(grep -r "$dep" --include="*.ts" --include="*.tsx" --include="*.js" src/ | grep -c "import\|require")
  [ "$count" -eq 0 ] && echo "UNUSED DEP: $dep (0 imports in src/)"
done

# Python: For each requirement, check if imported
for dep in $(grep -v "^#\|^$" requirements.txt | sed 's/[>=<].*//' | sed 's/\[.*\]//'); do
  # Normalize: hyphens to underscores (pydantic-settings → pydantic_settings)
  import_name=$(echo "$dep" | tr '-' '_')
  count=$(grep -r "$import_name\|$dep" --include="*.py" . | grep -c "import\|from")
  [ "$count" -eq 0 ] && echo "UNUSED DEP: $dep (0 imports)"
done
```

**Interpretations-Matrix:**

| Befund | Moegliches Ergebnis | Aktion |
|--------|---------------------|--------|
| Dependency mit 0 Imports | Echt ungenutzt | `npm uninstall` / entferne aus requirements.txt |
| Dependency nur von anderen ungenutzten Dateien importiert | Transitiv ungenutzt (Kaskade) | Beide entfernen |
| Build-Plugin (PostCSS, Vite-Plugin, etc.) | Wird in Config referenziert, nicht in src/ | FALSE POSITIVE — behalten |
| `@types/*` ohne Basis-Package | Types-Package fuer entferntes Dependency | Entfernen |
| DevDependency (Storybook, Test-Framework) | Nur in Dev-Tooling genutzt | Pruefen ob Dev-Tooling noch aktiv ist |

**Exception:** Small, well-tested utilities (3-5 lines) that avoid adding a dependency are acceptable. Only flag NIH when the dependency is ALREADY installed. For unused deps: always flag, but mark build-plugins as FALSE POSITIVE.

### Dimension 9: LSP & Static Analysis
**Focus:** What do the actual compiler/linter tools report?

**Execution:**
1. Detect project type from config files
2. Run the appropriate tool(s)
3. Parse and categorize output

**TypeScript projects:**
```bash
# Type errors
npx tsc --noEmit --pretty 2>&1 | head -100

# Lint violations (if eslint configured)
npx eslint <target-files> --format json 2>&1
```

**Python projects:**
```bash
# Type errors (if pyright/mypy configured)
pyright <target-files> 2>&1 | head -100
# or
python -m mypy <target-files> 2>&1 | head -100

# Lint violations
python -m ruff check <target-files> --output-format json 2>&1
# or
python -m flake8 <target-files> --format json 2>&1
```

**Categorize results:**
- **ERRORS**: Type errors, undefined variables, import errors → Must fix
- **WARNINGS**: Unused variables, unreachable code, implicit any → Should fix
- **STYLE**: Formatting, naming convention violations → Nice to fix

**If no tooling is configured:** Skip this dimension and note it in the report. Do not install tools — just recommend setup.

---

## Execution Flow

### Step 1: Determine Scope
Read the target file(s). If a directory is given, use `Glob` to find source files, then confirm scope with user if >20 files.

### Step 2: Detect Stack
Check for `package.json`, `tsconfig.json`, `pyproject.toml`, `.eslintrc*`, `ruff.toml`, etc. to know which tools and idioms apply.

### Step 3: Run LSP/Static Analysis (Dimension 9)
Run first because it provides ground truth. Feed results into other dimensions.

### Step 4: Run Dimensions 1-8
For each file in scope, analyze through all 8 remaining dimensions. For large scopes (>5 files), spawn parallel Explore agents per file.

### Step 5: Aggregate and Report

```markdown
# Code Microscope: [File/Scope]

## Summary
| Dimension | Status | Issues |
|-----------|--------|--------|
| 1. Naming | ✅ PASS | - |
| 2. Error Handling | ❌ FAIL | 3 unhandled async |
| 3. Standards | ⚠️ WARN | 2 non-idiomatic |
| 4. Control Flow | ✅ PASS | - |
| 5. Data Flow | ❌ FAIL | Shape mismatch L42→L78 |
| 6. Execution | ⚠️ WARN | 1 off-by-one risk |
| 7. Duplication | ⚠️ WARN | 2 repeated blocks |
| 8. Library Usage | ❌ FAIL | Custom date util, date-fns installed |
| 9. LSP/Static | ❌ FAIL | 4 type errors |

## Critical Issues (Must Fix — Confidence ≥80)
[Details with exact line references: file:line | confidence score]

## Warnings (Should Fix — Confidence ≥80)
[Details with confidence scores]

## Suggestions (Nice to Fix)
[Details]

## LSP Output (Raw)
[Filtered compiler/linter output]
```

---

## Severity Framework

| Severity | Criteria | Example |
|----------|----------|---------|
| **CRITICAL** | Will cause runtime error or data loss | Unhandled promise, off-by-one writing to DB |
| **WARNING** | Works but fragile or misleading | Wrong variable name, missing error context |
| **INFO** | Style/improvement opportunity | Non-idiomatic pattern, available library not used |

---

## Triage Matrix

| Scope | Skip Dimensions |
|-------|----------------|
| Config files (JSON/YAML) | 1, 3, 4, 6, 7, 8 |
| Test files | 7, 8 |
| Type definitions only | 4, 5, 6, 7, 8 |
| CSS/styling | 2, 4, 5, 6, 8, 9 |
| Documentation/comments only | All except 1 |

---

## Anti-Patterns to Flag

1. **Naming lies** — Variable name says one thing, value is another (`isActive` that holds a count)
2. **Error graveyard** — Catch blocks that bury errors without logging or re-throwing
3. **Reinvented wheel** — Custom implementation when installed library provides the same thing
4. **Copy-paste drift** — Duplicated code blocks that have diverged slightly (one was updated, the other wasn't)
5. **Phantom types** — TypeScript `any` or `as unknown as X` bypassing the type system
6. **Stale closures** — React hooks capturing old values because dependency array is wrong
7. **Boundary blindness** — No handling for empty input, null, zero, or max values
8. **Magic values** — Hardcoded numbers/strings without explanation (`if (status === 3)`)

---

## Related

- `/deep-review` — Diff-level review (PRs, commits)
- `/design-principles-audit` — Module-level design (SOLID, coupling)
- `/cto-architect-review` — Repo-level structure audit
- `/system-architecture-audit` — System-level boundaries
