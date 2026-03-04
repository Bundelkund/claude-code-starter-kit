---
name: cto-architect-review
version: 2.3.0
description: CTO-Level repository audit with Lean Six Sigma methodology. READ-ONLY — produces report only.
triggers:
  - cto review
  - cto audit
  - repo audit
  - architecture review
  - code quality audit
allowed-tools:
  - Read
  - Grep
  - Glob
  - Bash(git:*)
  - Bash(ls:*)
  - Bash(find:*)
  - Bash(wc:*)
  - Bash(du:*)
  - Bash(cat:*)
---

# Skill: CTO Architect Review

## Purpose

CTO-level repository audit using Lean Six Sigma DMAIC methodology. Evaluates repository structure, code organization, documentation quality, and waste patterns. Produces a graded report with prioritized action items.

> READ-ONLY audit skill. Produces a report. Never auto-modifies code or files.

---

## Activation

Triggered when the user says: `cto review`, `cto audit`, `repo audit`, `architecture review`, `code quality audit`

**Scope clarification**: If the user does not specify a target repository or directory, ask once:
> "Which repository or directory should I audit? (or press Enter to audit the current working directory)"

---

## Framework: DMAIC + TIMWOODS

**DMAIC** (Define, Measure, Analyze, Improve, Control) structures the audit phases.

**TIMWOODS** waste types applied to code repositories:
- **T**ransportation — data moving between layers unnecessarily
- **I**nventory — unused files, dead code, stale branches
- **M**otion — developers navigating complex folder structures
- **W**aiting — blocking patterns, synchronous where async needed
- **O**ver-production — over-engineering, premature abstraction
- **O**ver-processing — redundant transformations, unnecessary wrappers
- **D**efects — bugs, type errors, unhandled edge cases
- **S**kills — expertise not utilized, wrong tool for the job

---

## Execution: 12 CTO Rules

### Rules 1-4: Standard Quality

**Rule 1: Git Hygiene**

Check for forbidden filename patterns:
```bash
git ls-files | grep -E "_v[0-9]+\.|_FINAL\.|_backup\.|_old\.|[0-9]{4}-[0-9]{2}-[0-9]{2}"
```

- Forbidden: `_v2`, `_FINAL`, `_backup`, `_old`, dates in filenames (e.g., `config-2024-01-15.json`)
- Required: kebab-case for all files and folders
- Check: Are `.backup` or `.bak` files committed?

**Rule 2: Root Directory Cleanliness**

Acceptable root-level items: `README.md`, `.gitignore`, `package.json`, `tsconfig.json`, `pyproject.toml`, `Makefile`, `docker-compose.yml`, `.env.example`, and dot-config files for standard tools.

Flag: Source code files at root, business logic in root scripts, non-standard directories at root without explanation.

Expected structure:
- Application code: `/src`
- Documentation: `/docs`
- Tests: `/tests` or `/src/__tests__`
- Infrastructure: `/infra` or `/deploy`

**Rule 3: Tool vs Product Separation**

Check `.gitignore` for tool directories:
```bash
cat .gitignore | grep -E "\.vscode|\.idea|\.cursor"
```

- `.claude/`, `.vscode/`, `.idea/`, `.cursor/` should be in `.gitignore` OR committed intentionally (document why)
- Node modules, build artifacts, cache directories must be gitignored
- Flag: Committed IDE settings that are developer-specific

**Rule 4: Over-Engineering Detection**

Calculate documentation-to-code ratio:
```bash
find . -name "*.md" -not -path "*/node_modules/*" | xargs wc -l 2>/dev/null | tail -1
find . -name "*.ts" -o -name "*.py" -o -name "*.js" -not -path "*/node_modules/*" | xargs wc -l 2>/dev/null | tail -1
```

- Doc:Code ratio >0.5 = WARNING (more docs than half the code)
- Doc:Code ratio >1.0 = CRITICAL (more docs than code)
- Abstraction layers: count wrapper files that only re-export or forward calls
- Flag: Factory factories, adapter adapters, proxy classes with no logic

---

### Rules 5-8: Lean Six Sigma Waste Detection

**Rule 5: Duplicate Analysis (Over-production Waste)**

Search for semantically similar files:
```bash
find . -name "*.ts" -o -name "*.py" | head -100
```

- Files with similar names in different directories (`utils.ts` in 3 places)
- Copy-paste patterns: identical function signatures in multiple files
- Near-duplicate config files with minor variations
- Multiple files implementing the same concept (e.g., `auth.ts`, `authentication.ts`, `authHelper.ts`)

Severity: WARNING for 2 duplicates, CRITICAL for 3+

**Rule 6: Sharding Potential (Motion Waste)**

Find large files:
```bash
find . -name "*.ts" -o -name "*.py" -o -name "*.js" | xargs wc -l 2>/dev/null | sort -rn | head -20
```

- Files >500 LOC: document as sharding candidates (WARNING)
- Files >1000 LOC: CRITICAL — must be split
- Exception: auto-generated files (note them but do not penalize)
- Document each candidate with: filename, current LOC, suggested split strategy

**Rule 7: Disconnected/Unused Functions (Skills Waste)**

Search for dead code indicators:
```bash
# Functions exported but never imported (approximate)
grep -r "export function\|export const\|export class\|export default" --include="*.ts" -l
grep -r "export def\|__all__" --include="*.py" -l
```

- Exported symbols that are never imported elsewhere
- Functions with no call sites in the codebase
- Commented-out code blocks (>5 lines)
- TODO comments older than 90 days (check git blame)

**Rule 8: Documentation Architecture**

Check CLAUDE.md or equivalent:
```bash
wc -l CLAUDE.md 2>/dev/null || wc -l README.md 2>/dev/null
```

- Primary instruction file (CLAUDE.md, AGENTS.md, etc.) must be <200 lines
- Progressive disclosure: detail should be in linked sub-documents, not inline
- Monolithic docs (single file >500 lines) = CRITICAL
- Check: Are there "Deep Dives" linked from the main doc, or is everything crammed in?

---

### Rules 9-12: Runtime and Structure

**Rule 9: Hidden Folders Check**

```bash
find . -maxdepth 2 -name ".*" -type d | grep -v ".git\|node_modules\|.next\|.nuxt\|.venv\|__pycache__"
```

- Expected: `.git`, `.github`, `.claude`, `.vscode`, `.idea`, `.env*` (files, not dirs)
- Flag: Unexpected dot-directories that are not standard tooling
- Flag: Dot-directories containing source code or business logic

**Rule 10: Empty and Cache Folder Detection**

```bash
find . -type d -empty -not -path "*/node_modules/*" -not -path "*/.git/*"
find . -name "*.pyc" -o -name "__pycache__" -o -name ".DS_Store" | head -20
```

- Empty directories committed to git = WARNING (add `.gitkeep` or remove)
- Build artifacts committed (`dist/`, `build/`, `.next/`) = CRITICAL
- Cache files committed (`.pyc`, `__pycache__`, `.DS_Store`) = WARNING

**Rule 11: Config Placement Check**

- Configurations should be centralized, not scattered
- Flag: Environment config in 3+ different formats (`.env`, `config.json`, `settings.yaml` all used simultaneously)
- Check: Is there a single config loading pattern, or are configs read differently in different modules?
- Flag: Hardcoded values that should be config (magic strings, hardcoded URLs, hardcoded ports)

**Rule 12: Semantic Folder Duplicates**

Check for folders with overlapping semantics:
```bash
ls -la src/ 2>/dev/null
```

Common problematic pairs:
- `utils/` AND `helpers/` — pick one
- `types/` AND `interfaces/` — pick one
- `lib/` AND `services/` — define the distinction
- `api/` AND `endpoints/` AND `routes/` — consolidate
- `constants/` AND `config/` AND `settings/` — one source of truth

---

## Output Format

```markdown
# CTO Architect Review — [Repository Name] — [Date]

## Grade: [1-6]
## Sigma Level: [1σ-6σ]

### Grading Scale
| Grade | Description | Sigma |
|-------|-------------|-------|
| 1 | Excellent — production-ready structure | 6σ |
| 2 | Good — minor improvements needed | 5σ |
| 3 | Acceptable — notable issues, not blocking | 4σ |
| 4 | Below standard — multiple systemic issues | 3σ |
| 5 | Poor — significant rework needed | 2σ |
| 6 | Critical — fundamental structural problems | 1σ |

## Executive Summary
[2-3 sentences on overall state]

## Rule-by-Rule Findings

### Rule 1: Git Hygiene — [PASS/WARN/FAIL]
[Evidence + specific files if violated]

### Rule 2: Root Directory — [PASS/WARN/FAIL]
[Evidence]

[... through Rule 12]

## Action Plan

### P0 — Fix Now (Blocking)
- [Specific action with file reference]

### P1 — Next Sprint
- [Specific action]

### P2 — Backlog
- [Specific action]

### P3 — Nice-to-Have
- [Specific action]

## TIMWOODS Waste Summary
| Waste Type | Present? | Severity | Primary Example |
|------------|----------|----------|-----------------|
| Over-production | Yes/No | HIGH/MED/LOW | [file or pattern] |
| Inventory | Yes/No | ... | ... |
[... all 8 types]

## Known Issues Feed
[Systemic findings — only added to known-issues.md on explicit user confirmation]
```

---

## Anti-Patterns to Call Out

- **Audit without evidence**: Every finding must reference a specific file, line, or git output
- **Penalty for intentional choices**: If a pattern is documented as intentional (e.g., committed `.vscode/` with a comment explaining why), do not penalize — note it as acknowledged
- **Over-penalizing early-stage projects**: A prototype has different standards than a production system — note project maturity in the executive summary
- **Auto-writing known issues**: Never write to `known-issues.md` without explicit user confirmation
- **Grade inflation**: A grade 1 requires zero P0/P1 violations. Be honest.
