# Adoption Guide

> Step-by-step onboarding for Claude Code Starter Kit.

## Phase 1: Foundation (Day 1, ~15 minutes)

### 1.1 Install the framework

Copy the `.claude/` directory into your project root:

```bash
cp -r /path/to/claude-code-starter-kit/.claude/ /path/to/your-project/.claude/
```

### 1.2 Customize CLAUDE.md

Edit `.claude/CLAUDE.md`:
- Replace the project description with yours
- Update the tech stack section
- Adjust build/test commands
- Keep the rules table as-is — it's universal

### 1.3 Activate hooks

```bash
cp .claude/settings.local.example.json .claude/settings.local.json
```

This gives you:
- **file_protector.py** — Blocks editing `.env`, credentials, secrets
- **auto_format.sh** — Runs Prettier/Black/jq after every edit

Verify hooks work by starting Claude Code and attempting to edit a `.env` file — it should be blocked.

### 1.4 First test

Open Claude Code in your project and ask:
```
Read my CLAUDE.md and tell me what rules are configured.
```

Claude should respond with the rules table. This confirms the framework is loaded.

---

## Phase 2: The Full Process (Week 1, ~30 minutes)

### 2.1 Brainstorm a feature

Start with an idea and run:
```
/brainstorm
```

This guides you through collaborative requirements gathering (max 7 questions). Output: a lightweight requirements document.

### 2.2 Create a spec (for medium+ features)

```
/spec-creation
```

The 5-phase pipeline analyzes your codebase first, then asks informed questions. Output: `.specs/[feature]/` with requirements, acceptance criteria, and implementation plan.

### 2.3 Run your first deep review

Make some changes to your code, then:
```
/deep-review
```

The 9-layer review will analyze your changes and produce categorized findings.

### 2.4 Run a security audit

```
/security-audit
```

Scans for OWASP vulnerabilities, dependency CVEs, hardcoded secrets, and more. Use before any deployment.

### 2.5 Start tracking known issues

After reviews, Claude may suggest adding findings to `known-issues.md`. Approve the ones that are genuinely recurring.

---

## Phase 3: Orchestrator Patterns (Week 2, 1-2 hours)

### 3.1 Read the orchestrator docs

In order:
1. [Progressive Disclosure](.claude/orchestrator/progressive-disclosure.md)
2. [Agent-First Pattern](.claude/orchestrator/agent-first-pattern.md)
3. [Multi-Agent Workflows](.claude/orchestrator/multi-agent-workflows.md)

### 3.2 Try agent delegation

For your next moderate task (5-30 min), ask Claude to spawn a developer agent instead of doing it directly:

```
Spawn a developer agent to implement [feature].
Context: [relevant files]
Success criteria: [what done looks like]
```

Compare the quality and token usage vs direct execution.

### 3.3 Create your first custom skill

Identify a task you do repeatedly (e.g., "check test coverage", "validate API contracts"). Create a skill:

```
.claude/skills/your-skill/SKILL.md
```

Use the [INDEX.md](.claude/skills/INDEX.md) examples as templates.

---

## Phase 4: Advanced Patterns (Week 3+)

### 4.1 Multi-agent orchestration

For larger features, use the ralph-agents pattern:
1. Define features in a PRD file
2. Run `/ralph-agents` to orchestrate parallel implementation
3. Each feature gets its own agent with isolated context

### 4.2 Agent teams (experimental)

For full-stack features spanning database, backend, and frontend:
1. Use `/build-with-agent-team` with the Contract-First protocol
2. Upstream agents define interfaces first
3. Downstream agents implement against contracts

### 4.3 Quality gates

For complex tasks (>30 min), enforce the full quality gate chain:
Architecture → Planning → Execution → Code Review → Testing → Documentation → Session Memory

### 4.4 Retrospectives

After significant work, run `/retrospective` to:
- Score compliance (0-100)
- Identify missed skill/agent opportunities
- Generate improvement recommendations
- Feed systemic issues to known-issues.md

---

## What Success Looks Like

| Metric | Before | After |
|--------|--------|-------|
| Compound errors | Frequent in long sessions | Isolated to single agents |
| Context usage | Bulk-loaded, exhausted fast | Progressive, lasts longer |
| Code quality | Depends on Claude's mood | Enforced by hooks + review skills |
| Recurring issues | Forgotten between sessions | Tracked in known-issues.md |
| Complex task quality | Variable | Gated by 9-stage framework |

## Common Mistakes

1. **Over-configuring on Day 1** — Start with CLAUDE.md + 2 hooks. Add more as you hit real problems.
2. **Running all skills on every change** — `/deep-review` for code changes, `/cto-architect-review` quarterly.
3. **Ignoring known-issues.md** — The value compounds over time. Review it monthly.
4. **Forcing agent delegation for trivial tasks** — Direct execution is fine for < 5 min tasks.
5. **Not customizing CLAUDE.md** — A generic CLAUDE.md is barely better than none. Make it specific.
