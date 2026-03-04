# Claude Code Starter Kit

> A production-ready orchestration framework for Claude Code. Hooks, skills, agent workflows, and architectural patterns — ready to drop into any project.

## The Problem

LLMs are probabilistic. **90% accuracy per step = 59% accuracy over 5 steps.**

The more steps a task requires, the more errors compound. Without guardrails, Claude Code will:
- Skip validation steps it "thinks" aren't needed
- Forget context from earlier in long sessions
- Make different assumptions in parallel agents
- Silently introduce issues that only surface later

## The Solution

This starter kit provides **three layers of defense**:

1. **Deterministic Hooks** — Automated enforcement that runs on every tool call. No forgotten steps, no skipped validation. Claude can't bypass what it doesn't control.

2. **Reusable Skills** — Structured prompts for complex tasks (code review, architecture audit, retrospectives). Consistent quality every time, not dependent on what Claude "remembers."

3. **Agent Orchestration Patterns** — Documented patterns for when and how to delegate to sub-agents. Isolated execution contexts prevent compound errors.

## What's Included

```
.claude/
├── CLAUDE.md                          # Operating principles (read first)
├── known-issues.md                    # Recurring problem tracker (template)
├── settings.local.example.json        # Hook configuration starter
├── hooks/
│   ├── file_protector.py              # Blocks editing .env, credentials
│   ├── auto_format.sh                 # Auto-formats code after edits
│   └── worktree_guard.sh             # Warns when working on main
├── orchestrator/
│   ├── agent-first-pattern.md         # Why agents > direct execution
│   ├── multi-agent-workflows.md       # Sequential / Parallel / Pipeline
│   ├── quality-gates.md               # 9-stage quality framework
│   ├── progressive-disclosure.md      # Load only what you need
│   └── memory-system.md              # 3-tier session memory
└── skills/
    ├── INDEX.md                       # Skill registry
    ├── retrospective/                 # Process reflection & compliance
    ├── cto-architect-review/          # Repo structure audit (Lean Six Sigma)
    ├── deep-review/                   # 9-layer entropy-reducing code review
    ├── system-architecture-audit/     # System boundaries & responsibilities
    ├── design-principles-audit/       # SOLID, coupling, cohesion
    ├── ralph-agents/                  # Multi-agent feature orchestration
    └── build-with-agent-team/         # Agent team collaboration (experimental)
```

## Quick Start

### 1. Copy into your project (5 minutes)

```bash
# Copy the .claude directory into your project root
cp -r .claude/ /path/to/your-project/.claude/

# Copy and customize settings
cp .claude/settings.local.example.json /path/to/your-project/.claude/settings.local.json
```

### 2. Adapt CLAUDE.md (10 minutes)

Edit `.claude/CLAUDE.md` to match your project:
- Update the tech stack description
- Adjust project structure paths
- Keep the rules table as-is (it's universal)

### 3. Activate hooks (2 minutes)

The `settings.local.example.json` comes with 3 essential hooks pre-configured:
- **file_protector.py** — Prevents editing `.env`, credentials, secrets
- **auto_format.sh** — Runs Prettier/Black/jq after every file edit
- **worktree_guard.sh** — Warns when committing directly to main

### 4. Try a skill

```
# In Claude Code, run:
/deep-review          # 9-layer code review of your latest changes
/cto-architect-review # Full repo structure audit
/retrospective        # Reflect on your last task
```

## Architecture Concepts

Read these in order when you want to understand the "why":

1. **[Progressive Disclosure](.claude/orchestrator/progressive-disclosure.md)** — Never bulk-load docs. INDEX first, drill down as needed.
2. **[Agent-First Pattern](.claude/orchestrator/agent-first-pattern.md)** — Orchestrator delegates, never executes directly.
3. **[Multi-Agent Workflows](.claude/orchestrator/multi-agent-workflows.md)** — When to use Sequential vs Parallel vs Pipeline.
4. **[Quality Gates](.claude/orchestrator/quality-gates.md)** — 9 gates for complex tasks.
5. **[Memory System](.claude/orchestrator/memory-system.md)** — How to persist context across sessions.

## Adoption Path

See [docs/adoption-guide.md](docs/adoption-guide.md) for a step-by-step onboarding plan.

| Phase | What | Time |
|-------|------|------|
| Day 1 | CLAUDE.md + file_protector hook | 15 min |
| Week 1 | `/deep-review` and `/cto-architect-review` skills | 30 min |
| Week 2 | Orchestrator docs, custom skills | 1-2 hours |
| Week 3+ | Agent workflows (ralph-agents) | As needed |

## Customization

### Adding your own skills

Create `.claude/skills/your-skill/SKILL.md` with YAML frontmatter:

```yaml
---
name: your-skill
version: 1.0.0
description: What it does
triggers:
  - keyword1
  - keyword2
allowed-tools:
  - Read
  - Grep
  - Glob
---

# Your Skill Name

Instructions for Claude Code...
```

### Adding hooks

Add to `.claude/settings.local.json` under `hooks`:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [{ "type": "command", "command": "python3 .claude/hooks/your_hook.py" }]
      }
    ]
  }
}
```

Hook protocol: Read JSON from stdin, write to stderr for messages, exit 0 (allow) or exit 2 (block).

## License

MIT
