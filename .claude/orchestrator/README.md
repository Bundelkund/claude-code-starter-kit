# Orchestrator Documentation

> Architectural patterns for Claude Code agent orchestration. Read these when you need to understand the "why" behind the framework.

## Documents

| Doc | Purpose | Read when... |
|-----|---------|-------------|
| [Progressive Disclosure](progressive-disclosure.md) | Load only what you need | Starting with the framework |
| [Agent-First Pattern](agent-first-pattern.md) | Delegate, don't execute | Deciding how to structure agents |
| [Multi-Agent Workflows](multi-agent-workflows.md) | Sequential / Parallel / Pipeline | Coordinating multiple agents |
| [Quality Gates](quality-gates.md) | 9-stage verification | Working on complex tasks |
| [Memory System](memory-system.md) | Persist context across sessions | Setting up session continuity |

## Reading Order

1. **Progressive Disclosure** — The foundation. Everything else builds on this.
2. **Agent-First Pattern** — Why agents are better than direct execution.
3. **Multi-Agent Workflows** — When you need more than one agent.
4. **Quality Gates** — Ensuring complex work meets standards.
5. **Memory System** — How to not lose context between sessions.
