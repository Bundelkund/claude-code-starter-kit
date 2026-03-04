---
name: design-principles-audit
version: 1.1.0
description: Audit module/class-level design quality against SOLID, Clean Architecture, and Coupling/Cohesion principles.
triggers:
  - design audit
  - solid audit
  - coupling analysis
  - cohesion check
  - design principles
allowed-tools:
  - Read
  - Grep
  - Glob
  - Bash(git:*)
  - Bash(wc:*)
  - Bash(find:*)
  - Task
---

# Skill: Design Principles Audit

## Purpose

Audit module and class-level design quality against SOLID principles, Clean Architecture, and coupling/cohesion metrics. Language-agnostic — works with Python, TypeScript, JavaScript, and other languages.

> READ-ONLY audit skill. Produces a report. Never auto-modifies code or files.

---

## Activation

Triggered when the user says: `design audit`, `solid audit`, `coupling analysis`, `cohesion check`, `design principles`

**Scope setup**: Identify target modules before auditing:
1. List source directories to understand module structure
2. Read any architecture documentation that defines layer responsibilities
3. Clarify scope if needed (all modules, or specific ones?)

---

## Positioning vs Other Audit Skills

| Skill | Focus |
|-------|-------|
| `deep-review` | What changed (diff-based, PR-level) |
| `cto-architect-review` | Repository structure, file organization, waste patterns |
| `system-architecture-audit` | System components, frontend/backend boundaries, runtime behavior |
| `design-principles-audit` | Module/class design, SOLID principles, coupling/cohesion (this skill) |

Use this skill when the question is "is the code well-structured internally?" — not "are responsibilities in the right layer?" (that is `system-architecture-audit`).

---

## Theoretical Foundation

**SOLID Principles:**
- **S**ingle Responsibility — one reason to change
- **O**pen/Closed — open for extension, closed for modification
- **L**iskov Substitution — subtypes are substitutable for base types
- **I**nterface Segregation — clients shouldn't depend on methods they don't use
- **D**ependency Inversion — depend on abstractions, not concretions

**Ousterhout's "A Philosophy of Software Design"** key concepts:
- **Deep Modules** — simple interface, complex implementation is GOOD
- **Shallow Modules** — complex interface, simple implementation is BAD (wrapper anti-pattern)
- **Define Errors Out of Existence** — design APIs that cannot produce invalid states
- **Information Hiding** — complexity should be buried, not exposed

**Clean Architecture layers** (dependency direction: always inward):
```
External (DB, HTTP, UI) → Adapters → Use Cases → Domain
```
- Domain knows nothing about external systems
- Use cases know nothing about HTTP or DB specifics
- Adapters translate between layers

---

## Execution: 6 Audit Dimensions

### Dimension 1: Single Responsibility

**God file detection:**
```bash
find . -name "*.ts" -o -name "*.py" -o -name "*.js" | grep -v node_modules | xargs wc -l 2>/dev/null | sort -rn | head -20
```

Thresholds:
- >500 LOC: WARNING — candidate for splitting
- >1000 LOC: CRITICAL — must be split

**Mixed concern detection** — flag files that contain multiple of:
- HTTP/request handling
- Database access
- Business logic / calculations
- UI rendering or template generation
- External API calls
- Authentication/authorization

Each of these belongs in its own module. Mixing two or more in one file is a responsibility violation.

**Ousterhout shallow module check:**
Flag files where:
- The entire file is <20 LOC and only re-exports or forwards calls
- The function signature is more complex than the implementation
- The abstraction provides no simplification to the caller

Example of BAD shallow wrapper:
```typescript
// getUserById.ts — shallow module, adds no value
export async function getUserById(id: string) {
  return await db.users.findById(id);
}
```

Example of GOOD deep module:
```typescript
// userRepository.ts — hides DB schema, connection, error handling, caching
export async function getUserById(id: string): Promise<User | null> {
  // 50 lines of: caching, connection pooling, schema mapping, retry logic
}
```

---

### Dimension 2: Dependency Direction

**Principle:** High-level modules should not import from low-level implementation details. Dependencies flow from outer layers to inner layers — never outward.

**Violation pattern — business module importing SDK directly:**

Python example (violation):
```python
# business_logic/user_service.py
from anthropic import Anthropic  # VIOLATION: provider import in business logic
```

Python example (correct):
```python
# business_logic/user_service.py
from .llm_factory import get_client  # abstraction boundary respected
```

TypeScript example (violation):
```typescript
// services/orderService.ts
import { createClient } from '@supabase/supabase-js';  // VIOLATION
```

**Check patterns:**
```bash
# Python: provider imports in business logic
grep -r "from anthropic\|from openai\|from boto3\|import psycopg2\|from supabase" --include="*.py" 2>/dev/null | grep -v "factory\|adapter\|provider\|infrastructure\|config"

# TypeScript: provider imports in business logic
grep -r "from '@supabase\|from 'openai\|from 'aws-sdk\|from '@aws" --include="*.ts" 2>/dev/null | grep -v "factory\|adapter\|provider\|infrastructure\|config\|\.d\.ts"
```

**Expected dependency patterns by layer:**
- Domain/Entities: imports nothing from other layers
- Use Cases: imports domain types only
- Services: imports use cases and adapters
- Adapters/Infrastructure: imports external SDKs, frameworks

---

### Dimension 3: Coupling and Cohesion

**Fan-Out (Coupling Metric):**

Count distinct modules imported by each file:
```bash
# TypeScript fan-out (approximate)
grep -r "^import " --include="*.ts" [target-file] | grep -v "node_modules" | wc -l

# Python fan-out (approximate)
grep -r "^from\|^import " --include="*.py" [target-file] | grep -v "#" | wc -l
```

Thresholds:
- Fan-out >5 distinct modules: WARNING — high coupling
- Fan-out >10 distinct modules: CRITICAL — this module knows too much

**Circular Dependency Detection:**
```bash
# Node/TypeScript: use madge if available
npx madge --circular src/ 2>/dev/null

# Python: approximate check
grep -r "from .module_a import" module_b.py 2>/dev/null
grep -r "from .module_b import" module_a.py 2>/dev/null
```

Any circular dependency = CRITICAL. Circular imports indicate missing abstraction layer.

**Cohesion check — functions in a module should relate to each other:**
- Read the function names in a file
- Ask: could these all be described by a single noun? (e.g., "User operations")
- If functions have nothing in common, the module lacks cohesion
- Flag: modules where functions span unrelated concepts (e.g., `parseDate` and `sendEmail` in the same utility file)

---

### Dimension 4: Interface Contracts

**Untyped public boundaries:**

```bash
# TypeScript: any at boundaries
grep -r ":\s*any\|as any\|Dict\[str, Any\]" --include="*.ts" --include="*.py" 2>/dev/null | grep -v "node_modules\|\.test\.\|\.spec\." | head -20

# Python: untyped function signatures
grep -r "^def \|^    def " --include="*.py" 2>/dev/null | grep -v "->.*:" | head -20
```

**Severity:**
- `Dict[str, Any]` or `any` at PUBLIC module boundaries: WARNING
- Functions without return type hints at public API: WARNING
- `object` or `unknown` types in critical paths: WARNING
- Internal helper functions: acceptable to be less strict

**Interface Segregation violations:**
- Interfaces/abstract classes with >10 methods = fat interface WARNING
- Consumers implementing interface but half the methods are empty/raise NotImplemented = CRITICAL

**Liskov Substitution violations:**
- Subclass raises exception for methods parent supports
- Subclass narrows input types (accepts less than parent)
- Subclass widens output types (returns more than parent contract)

---

### Dimension 5: Error Boundary Design

**Bare exception catching:**
```bash
# Python bare except
grep -rn "except:" --include="*.py" 2>/dev/null | grep -v "#\|test_\|_test"

# TypeScript bare catch
grep -rn "catch\s*(e)\s*{" --include="*.ts" 2>/dev/null | grep -v "test\|spec"
grep -rn "catch\s*(_)" --include="*.ts" 2>/dev/null | grep -v "test\|spec"
```

Bare `except:` or `catch(e) {}` = WARNING. They hide errors and make debugging impossible.

**Silent error returns** — CRITICAL:
```bash
# Functions that catch and return empty/falsy
grep -rn "except.*return ''\|except.*return None\|catch.*return null\|catch.*return ''" --include="*.py" --include="*.ts" 2>/dev/null | head -20
```

Pattern to flag:
```python
# CRITICAL — silent error swallowing
def get_user(id: str):
    try:
        return db.find(id)
    except Exception:
        return None  # caller can't distinguish "not found" from "DB error"
```

**Ousterhout's "Define Errors Out of Existence":**
Prefer designing APIs where errors cannot occur:
- Instead of `getUser()` that can return None or throw, use `findUser()` returning `Optional[User]` with explicit semantics
- Instead of functions that fail on invalid input, constrain the type so invalid input cannot be passed

---

### Dimension 6: Abstraction Leakage

**Definition:** Abstraction leakage occurs when implementation details of one layer escape into another layer that should not know about them.

**Common leakage patterns:**

**Orchestrator making direct DB queries** — CRITICAL:
```python
# VIOLATION: orchestrator knows about DB schema
class WorkflowOrchestrator:
    def run(self):
        users = db.execute("SELECT * FROM users WHERE status = 'active'")
```

**UI components knowing DB column names** — CRITICAL:
```tsx
// VIOLATION: component knows 'user_id' is a DB column
function UserCard({ data }) {
  return <div>{data.user_id}</div>  // should use typed User interface
}
```

**Framework-specific types in service layer** — WARNING:
```typescript
// VIOLATION: service layer knows about HTTP
async function getUserService(req: Request, res: Response) {
  // business logic mixed with HTTP handling
}
```

**Check patterns:**
```bash
# DB column naming patterns in frontend
grep -r "_id\|created_at\|updated_at" src/components/ src/pages/ --include="*.tsx" --include="*.ts" 2>/dev/null | head -10

# HTTP types in service files
grep -r "Request\|Response\|NextRequest\|FastAPI" src/services/ --include="*.ts" --include="*.py" 2>/dev/null | head -10

# Supabase/ORM types leaking into domain
grep -r "PostgrestResponse\|QueryResult\|Model\.objects" src/services/ src/domain/ --include="*.ts" --include="*.py" 2>/dev/null | head -10
```

---

## Quality Gates

| Metric | Pass | Warn | Fail |
|--------|------|------|------|
| God files (>500 LOC) | 0 | 1-2 | >2 |
| God files (>1000 LOC) | 0 | - | any |
| Direct provider imports in business logic | 0 | 1 (with TODO) | >1 |
| Fan-out >5 per module | 0 | 1-2 modules | >2 modules |
| Circular dependencies | 0 | - | any |
| Untyped public APIs | 0 | 1-3 | >3 |
| Bare except/catch | 0 | 1 | >1 |
| Silent error returns (catch → null/None/'') | 0 | - | any |
| DB access in orchestrator | 0 | - | any |
| Framework types in service layer | 0 | 1-2 | >2 |

---

## Output Format

```markdown
# Design Principles Audit — [Target Module/Repo] — [Date]

## Language/Framework
[Python/TypeScript/etc. — version if relevant]

## Scope
[Which modules were audited]

## Executive Summary
[2-3 sentences on overall design quality]

## Quality Gate Results
| Metric | Value | Status |
|--------|-------|--------|
[full table]

## Findings by Dimension

### Dimension 1: Single Responsibility
**Status**: PASS / WARN / CRITICAL
[Findings with specific file:line references]

**God Files:**
| File | LOC | Severity | Suggested Split |
|------|-----|----------|-----------------|
[list]

### Dimension 2: Dependency Direction
[Findings]

### Dimension 3: Coupling and Cohesion
**Fan-out leaders:**
| File | Fan-out | Severity |
|------|---------|----------|
[list]

**Circular dependencies:**
[list or "None detected"]

### Dimension 4: Interface Contracts
[Findings]

### Dimension 5: Error Boundary Design
[Findings]

### Dimension 6: Abstraction Leakage
[Findings]

## Refactoring Recommendations

### CRITICAL — Address Immediately
[Specific refactoring with before/after code sketch]

### WARNING — Address This Sprint
[Findings]

### INFO — Backlog
[Findings]

## Known Issues Feed
[Systemic findings — only added to known-issues.md on explicit user confirmation]
```

---

## Anti-Patterns to Call Out

- **Nitpicking test files**: Apply these rules to production code. Test files may use `any`, mock objects, and other patterns that would be violations in production code.
- **Penalizing intentional shallow wrappers**: If a wrapper exists for testability/mocking purposes and is documented, note it but do not penalize.
- **Over-applying Liskov**: LSP is about behavioral substitutability. Different implementations returning different values is not a violation — different implementations breaking the contract is.
- **Auto-writing known issues**: Never write to `known-issues.md` without explicit user confirmation.
- **Findings without file references**: Every finding must cite at least one specific file. "The codebase has coupling issues" is not acceptable.
