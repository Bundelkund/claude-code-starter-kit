---
name: brainstorm
description: "Explore requirements and approaches through collaborative dialogue before writing a requirements document. Use for feature ideas, problem framing, or when scope is unclear. Use when user says 'brainstorm', 'lass uns brainstormen', 'let's think about', 'was sollen wir bauen', 'hilf mir durchdenken', 'explore this idea', 'I'm not sure about the scope', or when an ideation output needs deeper exploration."
---

# Brainstorm

> Collaborative exploration of ideas BEFORE planning. Produces a lightweight requirements document.

**Pipeline position**: **`brainstorm`** → `spec-creation` → `ralph-agents` / `build-with-agent-team`

---

## Phase 0: Scope Assessment

Read ARGUMENTS. If an ideation file is referenced, read it. Otherwise check project CLAUDE.md for context.

Classify scope:

| Size | Signal | Output |
|------|--------|--------|
| **Small** | 1 clear question, <1h work | 5-10 bullets inline |
| **Medium** | Multiple questions, 1-3h work | Standard requirements.md |
| **Large** | Ambiguous scope, multi-day | Detailed requirements.md |

If user provides a complete, unambiguous request: skip dialogue, write requirements directly.

---

## Phase 1: Collaborative Dialogue

Use `AskUserQuestion` for every question. Rules:
- **ONE question at a time** — never batch
- **Prefer single-select** — give 3-4 options when natural choices exist
- **Multi-select ONLY** for compatible sets (goals, constraints, non-goals)
- Keep questions SHORT — context in the options, not the question stem
- **Max 7 questions** before converging

Question sequence (adapt to scope):

1. **Goal** — "Was soll am Ende anders sein?"
2. **Non-Goals** — "Was gehört NICHT dazu?" (establish early — scope creep prevention)
3. **Users/Context** — Who benefits? How do they interact?
4. **Constraints** — Tech, time, dependencies
5. **Approach** — If multiple valid paths exist, present as options (max 2 questions)

---

## Phase 2: Requirements Document

### Small (inline, no file)

```markdown
## Requirements: {Title}
- **Goal**: ...
- **Non-goals**: ...
- **Acceptance criteria**:
  - ...
  - ...
  - ...
- **Next step**: /spec-creation or /ralph-agents
```

### Medium/Large (write to file)

**Path**: `.specs/{slug}/requirements.md`

```yaml
---
title: {feature title}
date: {today}
source: brainstorm
scope: medium|large
---
```

**Sections**:
- **Goal** — One sentence: what changes for whom
- **Context** — Why now, what triggered this
- **Non-Goals** — Explicit scope exclusions
- **User Stories** — "Als [Rolle] möchte ich [Aktion], damit [Nutzen]" (if applicable)
- **Acceptance Criteria** — Testable, behaviour-focused bullets
- **Open Questions** — Deferred to planning (no implementation details here)
- **Next Step** — Which skill runs next

End with: "Requirements written. Run `/spec-creation` to formalize or `/ralph-agents` to jump straight to planning."

---

## Constraints

- Never include implementation details in requirements (no files, endpoints, schemas)
- Always establish non-goals early
- Max 7 `AskUserQuestion` calls per session
- Use `AskUserQuestion` tool — not inline numbered options
- Keep this file under 150 lines

## Integration

| Skill | Role |
|-------|------|
| `spec-creation` | Downstream: formalizes requirements into spec + plan |
| `ralph-agents` | Downstream: direct to agent build (skip spec) |
| `build-with-agent-team` | Downstream: full agent team implementation |
