---
name: security-audit
description: >
  Code-level security analysis across 6 dimensions: OWASP Top 10, dependency scanning (CVEs), secret detection,
  application-level RLS hardening, CSP analysis, and rate limiting assessment. Focuses on code-level vulnerabilities
  that static linting misses. Use when user says "security audit", "sicherheitscheck", "OWASP", "dependency scan",
  "secret detection", "CSP check", "rate limiting check", "vulnerability scan", "security review", "Sicherheitsaudit",
  "CVE check", "hardcoded secrets", "auth guard check", "injection check", or wants a security assessment of their codebase.
allowed-tools: Read, Grep, Glob, Bash(npm:*), Bash(pip:*), Bash(git:*), Bash(npx:*), Bash(python:*), Agent
---

# Security Audit - Code-Level Vulnerability Analysis

**Philosophy:** Linters catch syntax. Architecture reviews catch structure. Security audit catches the vulnerabilities that live inside well-structured, correctly-linted code — the ones that get exploited.

**Core Principle:** A codebase can pass all tests, have clean architecture, and follow every style guide, yet still be one `eval()` or leaked API key away from a breach. This skill systematically finds those gaps.

---

## When to Use

| Scenario | Use This | Use Instead |
|----------|----------|-------------|
| OWASP vulnerability scan of codebase | ✓ | |
| Check for hardcoded secrets/API keys | ✓ | |
| Verify API endpoints have auth guards | ✓ | |
| Dependency CVE check (npm/pip) | ✓ | |
| CSP header analysis | ✓ | |
| Rate limiting assessment | ✓ | |
| Code quality, naming, error handling | | `/code-microscope` |
| Module boundaries, SOLID principles | | `/design-principles-audit` |

---

## Complementarity Map

```
security-audit           → Code level (OWASP, secrets, auth guards, dependencies, headers) ← THIS
code-microscope          → Line level (naming, errors, logic, data flow)
deep-review              → Diff level (PR changes across review layers)
```

---

## Dynamic Context (vorgeladen)

### Stack Detection
!`cat package.json 2>/dev/null | head -25 || cat pyproject.toml 2>/dev/null | head -20 || echo "No manifest found"`

### Auth Pattern
!`grep -rl "supabase\|nextauth\|NextAuth\|jwt\|passport\|get_current_user\|getSession\|getUser" src/ app/ lib/ pages/ 2>/dev/null | head -10 || echo "No auth files found"`

### Environment Files
!`ls .env* 2>/dev/null || echo "No .env files"`
!`cat .gitignore 2>/dev/null | grep -i "env\|secret\|key" || echo "No secret patterns in .gitignore"`

### Dependency Audit Preview
!`npm audit --json 2>/dev/null | head -30 || pip-audit --format json 2>/dev/null | head -30 || echo "No audit tool available"`

---

## The 6 Dimensions

| # | Dimension | Weight | Focus |
|---|-----------|--------|-------|
| 1 | **OWASP Top 10** | 25% | XSS, Injection, Broken Auth, CSRF, Misconfiguration |
| 2 | **Dependency Scanning** | 20% | Known CVEs in npm/pip packages |
| 3 | **Secret Detection** | 20% | Hardcoded keys, tokens, passwords in code and config |
| 4 | **RLS Hardening (App-Level)** | 15% | Auth guards on endpoints, correct Supabase auth-context |
| 5 | **CSP Analysis** | 10% | Content-Security-Policy headers, unsafe-inline/eval |
| 6 | **Rate Limiting** | 10% | API endpoint protection against abuse |

### Confidence Scoring

Same framework as code-microscope. Only report findings with confidence >= 80.

| Score | Meaning | Action |
|-------|---------|--------|
| 0-79 | Unverified, possible false positive, theoretical risk | **SUPPRESS** |
| 80-100 | Verified: traced code path, confirmed exploitable or clearly missing | **REPORT** |

---

## Dimension Details

### Dimension 1: OWASP Top 10

Scan for the current OWASP Top 10 categories in application code:

**A01 - Broken Access Control:**
- Routes/endpoints without auth middleware
- Direct object reference without ownership check (`/api/users/{id}` accessible to any authenticated user)
- Missing role-based checks on admin routes
- `getServerSideProps`/API routes that skip auth validation

**A02 - Cryptographic Failures:**
- Sensitive data in localStorage (tokens, PII)
- HTTP instead of HTTPS in API URLs
- Weak hashing (MD5, SHA1 for passwords)
- Missing encryption for sensitive fields

**A03 - Injection:**
- SQL string concatenation instead of parameterized queries
- `eval()`, `exec()`, `Function()` with user input
- Template literal injection in database queries
- OS command injection via `child_process.exec` with unsanitized input
- Supabase `.rpc()` calls passing unsanitized user input

**A04 - Insecure Design:**
- Missing rate limiting on auth endpoints (login, register, password reset)
- No account lockout after failed attempts
- Predictable resource IDs (sequential integers instead of UUIDs)

**A05 - Security Misconfiguration:**
- Debug mode enabled in production configs
- Default credentials in config files
- Stack traces exposed in error responses
- Overly permissive CORS (`Access-Control-Allow-Origin: *`)

**A06 - Vulnerable Components:** → See Dimension 2

**A07 - Authentication Failures:**
- JWT without expiration
- JWT secret in code instead of env var
- Missing token refresh logic
- Session not invalidated on logout

**A08 - Data Integrity Failures:**
- `dangerouslySetInnerHTML` without DOMPurify
- Deserialization of untrusted data
- Missing CSRF tokens on state-changing endpoints

**A09 - Logging Failures:**
- Sensitive data in log output (passwords, tokens, PII)
- No logging on auth events (login, failed attempts, privilege changes)
- Log injection via unsanitized user input in log messages

**A10 - SSRF:**
- User-controlled URLs in `fetch()`/`requests.get()` without allowlist
- Redirect URLs not validated against allowlist

### Dimension 2: Dependency Scanning

Run the appropriate tool based on project type:

**Node.js:**
```bash
npm audit --json 2>&1 | head -500
```

**Python:**
```bash
pip-audit --format json 2>&1 || python -m pip_audit --format json 2>&1
# Fallback: safety check
pip install safety 2>/dev/null && safety check --json 2>&1
```

**Classify findings:**
- **CRITICAL**: CVEs with CVSS >= 9.0, known exploits in the wild
- **HIGH**: CVEs with CVSS 7.0-8.9
- **MEDIUM**: CVEs with CVSS 4.0-6.9
- **LOW**: CVEs with CVSS < 4.0

If tools aren't available, check `package-lock.json` or `requirements.txt` manually for known problematic versions of common packages (e.g., older `lodash`, `axios`, `requests`).

### Dimension 3: Secret Detection

Grep the codebase for patterns that indicate hardcoded secrets:

```bash
# API keys and tokens
grep -rn --include="*.{ts,tsx,js,jsx,py,json,yaml,yml,env*,toml}" \
  -E "(sk-[a-zA-Z0-9]{20,}|ghp_[a-zA-Z0-9]{36}|AKIA[0-9A-Z]{16}|eyJ[a-zA-Z0-9_-]{30,}\.eyJ)" .

# Generic secret patterns
grep -rn --include="*.{ts,tsx,js,jsx,py}" \
  -E "(password|secret|api_key|apikey|token|private_key)\s*[:=]\s*['\"][^'\"]{8,}" .
```

**Check these locations specifically:**
- `.env` files committed to git (should be in `.gitignore`)
- `docker-compose.yml` with inline secrets
- Config files with hardcoded connection strings
- Test files with real API keys (not mock/test keys)
- Frontend code with backend API keys (browser-accessible)

**False positive filters:**
- Skip `*.example`, `*.template`, `*.sample` files
- Skip values that are clearly placeholders (`your-api-key-here`, `changeme`, `xxx`)
- Skip environment variable references (`process.env.API_KEY`, `os.environ["KEY"]`)

**Also check git history for recently removed secrets:**
```bash
git log --diff-filter=D --name-only --pretty=format: -- "*.env" | head -20
```

### Dimension 4: RLS Hardening (Application Level)

This dimension checks whether application code correctly leverages Supabase RLS — not the policies themselves, but how the app interacts with them.

**Checks:**
- **Service role key usage:** Grep for `service_role` or `SUPABASE_SERVICE_ROLE`. Every usage should be in server-side code only, never in client bundles. Flag any import in `pages/`, `app/`, or client components.
- **Anon key in server context:** Server-side code using `anon` key when it should use the user's JWT from the request session. This bypasses RLS-based user isolation.
- **Missing auth context:** Supabase client created without passing user session/JWT. Calls from `getServerSideProps` or API routes that don't pass `req.headers.authorization`.
- **Auth middleware gaps:** API routes or server actions that don't check `getSession()`/`getUser()` before performing data operations.
- **Direct DB access:** Any `pg` or `prisma` calls that bypass Supabase entirely (and thus bypass RLS).

**FastAPI-specific:**
- Endpoints missing `Depends(get_current_user)` or similar auth dependency
- Supabase client initialized with service key at module level instead of per-request with user token

**Next.js-specific:**
- Server components accessing Supabase without `createServerClient` from `@supabase/ssr`
- Middleware not protecting routes that require authentication
- API routes missing auth checks

### Dimension 5: CSP Analysis

Check for Content-Security-Policy configuration:

**Where to look:**
- `next.config.js` / `next.config.mjs` → `headers()` config
- `vercel.json` → headers section
- HTML `<meta http-equiv="Content-Security-Policy">` tags
- Server middleware setting CSP headers
- FastAPI middleware / Express middleware

**Evaluate the policy:**
- `default-src 'self'` should be the baseline
- `script-src 'unsafe-inline'` — flag as WARNING (blocks CSP's XSS protection)
- `script-src 'unsafe-eval'` — flag as CRITICAL (allows `eval()`)
- `style-src 'unsafe-inline'` — flag as INFO (common in CSS-in-JS, but note it)
- Missing `frame-ancestors` — clickjacking risk
- Missing `upgrade-insecure-requests` — mixed content risk
- Wildcard domains (`*.example.com`) — too permissive

**If no CSP exists:** Flag as WARNING and recommend a starter policy based on the detected stack.

### Dimension 6: Rate Limiting

Check whether API endpoints are protected against abuse:

**Where to look:**
- Express/Next.js: `express-rate-limit`, `rate-limiter-flexible`, or custom middleware
- FastAPI: `slowapi`, `fastapi-limiter`, or custom dependencies
- Vercel/Cloudflare: Platform-level rate limiting config

**Critical endpoints that MUST have rate limiting:**
- Authentication: login, register, password reset, OTP verification
- File upload endpoints
- AI/LLM API proxies (expensive compute)
- Public API endpoints (no auth required)

**If no rate limiting exists:** Flag as WARNING for auth endpoints (CRITICAL if the app is already in production), INFO for other endpoints.

---

## Execution Flow

### Phase 1: Reconnaissance

Stack, Auth-Pattern und Dependency-Status sind oben bereits vorgeladen. Vertiefe mit:
1. **Map entry points** — Find API routes, server actions, middleware files, page components
2. **Confirm auth pattern** — Validate the pre-loaded auth file list against actual implementation

### Phase 2: Automated Scans (Dimensions 2, 3)

Run dependency scanning and secret detection first — they're fast, deterministic, and provide hard evidence.

For larger codebases (>50 files), spawn parallel Agent subagents:
- Agent 1: Dependency scan (Dim 2)
- Agent 2: Secret detection (Dim 3)

### Phase 3: Code Analysis (Dimensions 1, 4, 5, 6)

Analyze code through OWASP, RLS, CSP, and rate limiting lenses. For repos with both frontend and backend:
- Analyze frontend and backend separately
- Pay special attention to the boundary (API calls, auth token passing)

### Phase 4: Report

```markdown
# Security Audit: [Project Name]

## Risk Summary
| Dimension | Status | Critical | Warning | Info |
|-----------|--------|----------|---------|------|
| 1. OWASP Top 10 | ❌ FAIL | 2 | 3 | 1 |
| 2. Dependencies | ⚠️ WARN | 0 | 4 | 2 |
| 3. Secrets | ✅ PASS | 0 | 0 | 1 |
| 4. RLS Hardening | ❌ FAIL | 1 | 2 | 0 |
| 5. CSP | ⚠️ WARN | 0 | 1 | 0 |
| 6. Rate Limiting | ⚠️ WARN | 0 | 1 | 2 |

**Overall Risk Score:** X/100

## Critical Findings (Must Fix)
[Each finding: file:line | dimension | confidence | description | remediation]

## Warnings (Should Fix)
[Same format]

## Informational
[Same format]

## Recommended Actions (Priority Order)
1. [Highest impact fix first]
2. ...

## Dependency Report
[npm audit / pip-audit summary]
```

**Severity scoring:** Critical = 15 pts deduction, Warning = 5 pts, Info = 1 pt. Score = 100 - deductions (floor 0).

---

## Triage Matrix

| Project Type | Skip/Reduce |
|-------------|-------------|
| Static site (no backend) | Dim 4, 6 (reduced) |
| API-only (no frontend) | Dim 5 (reduced CSP) |
| Internal tool (not public) | Dim 6 (INFO only) |
| Prototype/MVP | Report all but label severity contextually |

---

## Related Skills

- `/code-microscope` — Line-level code quality (error handling, logic correctness)
- `/deep-review` — PR-level review across multiple dimensions
