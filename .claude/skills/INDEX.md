# Skills Registry

> Reusable, structured prompts for Claude Code. Each skill is a SKILL.md file with YAML frontmatter.

**Total Skills**: 7

## Code Quality

| Skill | Description | Trigger |
|-------|-------------|---------|
| [deep-review](deep-review/SKILL.md) | 9-layer entropy-reducing code review | `/deep-review` |
| [cto-architect-review](cto-architect-review/SKILL.md) | Repo structure audit with Lean Six Sigma | `/cto-architect-review` |
| [system-architecture-audit](system-architecture-audit/SKILL.md) | System boundaries & responsibility distribution | `/system-architecture-audit` |
| [design-principles-audit](design-principles-audit/SKILL.md) | SOLID, coupling, cohesion analysis | `/design-principles-audit` |

## Orchestration

| Skill | Description | Trigger |
|-------|-------------|---------|
| [retrospective](retrospective/SKILL.md) | Process reflection & compliance scoring | `/retrospective` |
| [ralph-agents](ralph-agents/SKILL.md) | Multi-agent feature orchestration | `/ralph-agents` |
| [build-with-agent-team](build-with-agent-team/SKILL.md) | Agent team collaboration (experimental) | `/build-with-agent-team` |

## Adding Your Own Skills

Create `.claude/skills/your-skill/SKILL.md`:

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

Instructions here...
```

Key fields:
- `allowed-tools`: Restricts which tools the skill can use (security boundary)
- `triggers`: Keywords that activate the skill
- `disable-model-invocation`: Set `true` for skills that only launch external processes
