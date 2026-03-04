---
name: retrospective
version: 1.1.0
description: Systematic reflection on Claude Code orchestration process. Generates compliance score 0-100.
triggers:
  - retro
  - retrospective
  - review process
  - compliance check
allowed-tools:
  - Read
  - Grep
  - Glob
  - Bash(git:*)
  - Task
---

# Skill: Retrospective

## Purpose

Systematic post-session reflection on Claude Code orchestration quality. Generates a compliance score (0-100) based on evidence from the session. Produces prioritized action items — not generic advice.

> READ-ONLY audit skill. Produces a report. Never auto-modifies code or documentation.

---

## Activation

Triggered when the user says: `retro`, `retrospective`, `review process`, `compliance check`

**Prerequisite check**: If no tasks were executed in this session, immediately halt and inform the user:
> "No tasks executed this session. Retrospective requires at least one completed or attempted task to analyze."

---

## Execution: 8 Phases

### Phase 1: Evidence Collection

Gather raw facts before any evaluation.

**Sources to read (if they exist):**
- `session-state.yaml` or equivalent session memory file
- `.claude/MEMORY/` — any daily or session notes
- Git log of the session: `git log --oneline --since="8 hours ago"`
- Any `tasks.yaml` or sprint file that was active

**Collect:**
- Which tools were called (Read, Edit, Bash, Task, etc.)
- Which files were modified
- Which agents or skills were spawned
- What was completed vs attempted vs abandoned
- Any errors, retries, or unexpected outcomes

Do NOT evaluate yet — just collect.

---

### Phase 2: Orchestration Compliance Check

Evaluate adherence to the rules defined in `CLAUDE.md`. Score each rule 0-10.

| Rule | What to check | Max Score |
|------|---------------|-----------|
| Progressive Disclosure | Were INDEX.md files read before drilling into details? | 10 |
| Skills First | Was `.claude/skills/INDEX.md` checked before ad-hoc coding? | 10 |
| Delegation (>5 min tasks) | Were long tasks delegated to subagents? | 10 |
| Git Hygiene | No backup files, no dates in filenames, kebab-case? | 10 |
| Plan Mode | Were 3+ step tasks planned before execution? | 10 |
| Read Before Edit | Was every file read before being edited? | 10 |
| Verify Before Done | Were completions verified (run, test, check)? | 10 |
| Session Memory | Was session state updated after work? | 10 |
| Quality Gates | Were quality gates run before marking done? | 10 |
| Known Issues | Were P0/P1 patterns surfaced appropriately? | 10 |

**Total compliance score: 0-100**

Scoring guide:
- 90-100: Excellent — consistent, disciplined orchestration
- 70-89: Good — minor lapses, no systemic issues
- 50-69: Needs improvement — recurring skipped steps
- <50: Problematic — revisit process fundamentals

---

### Phase 3: Skill and Subagent Analysis

**Skills used this session:**
- List each skill that was explicitly triggered
- Note the outcome (helpful / partially helpful / unnecessary)

**Skills that should have been used but were NOT:**
- Compare tasks executed against `.claude/skills/INDEX.md`
- Identify missed opportunities (e.g., manual code review instead of spawning `deep-review`)

**Subagents used this session:**
- List any Task-spawned agents
- Assess: correct delegation or premature/late?

**Missed delegation candidates:**
- Any task >5 minutes that was executed directly in main context
- Any repeated pattern that could have been a skill

---

### Phase 4: Coordination Review

Evaluate multi-step and multi-agent coordination quality.

**Questions to answer with evidence:**
1. Were agents given clear, scoped tasks or vague requests?
2. Did any agent modify files that another agent was also modifying? (Parallel file conflict risk)
3. Were results from subagents validated before use?
4. Was orchestrator context kept lean (progressive disclosure)?
5. Were any tasks executed directly that should have been delegated?

**Anti-patterns to flag:**
- Orchestrator executing long tasks directly (compound error risk)
- Agents receiving context dumps instead of targeted prompts
- No validation between agent handoffs

---

### Phase 5: Lessons Learned and Documentation

Extract concrete, specific learnings from this session.

**Format for each lesson:**

```
LESSON: [One-line title]
Context: [What was being done]
What happened: [Specific event]
Why it matters: [Consequence or risk]
Pattern: [Generalizable rule]
```

**Categorize as:**
- Process pattern (orchestration, delegation, planning)
- Technical pattern (code, architecture, tooling)
- Communication pattern (prompting, scope clarity)

Aim for 2-5 specific lessons. Generic statements like "should plan more" are not acceptable — cite specific evidence.

---

### Phase 6: Improvement Recommendations

Prioritized action items using P0-P3 framework.

| Priority | Definition | Timeframe |
|----------|------------|-----------|
| P0 | Implement now — blocks quality or causes errors | This session |
| P1 | Next session — meaningful improvement | Next 1-3 sessions |
| P2 | Backlog — worth doing, not urgent | When capacity allows |
| P3 | Nice-to-have — low ROI | Optional |

Every retrospective must produce at least 1 P0 or P1 actionable item. If compliance is 95+, the minimum is 1 P2.

**Format for each recommendation:**
```
[P0/P1/P2/P3] [Title]
Problem: [Specific issue observed]
Action: [Concrete next step]
Owner: [Orchestrator / specific skill / specific agent]
Success criterion: [How to verify it's fixed]
```

---

### Phase 7: Automation Opportunities Analysis

Identify candidates for new hooks, skills, or agent patterns.

**For each candidate, estimate:**
- Frequency: How often would this run per session?
- Time saved: Minutes saved per occurrence
- Effort to build: Low / Medium / High
- ROI: (Frequency x Time saved) / Effort

**Candidate categories:**
- Hook candidates: Steps that must always happen (pre/post commit, session start)
- Skill candidates: Recurring multi-step patterns with clear inputs/outputs
- Agent candidates: Tasks that benefit from isolation and parallelism

Only surface candidates with positive ROI. Do not recommend automation for one-off tasks.

---

### Phase 8: Known Issues Feed

Surface systemic P0/P1 problems to `known-issues.md`.

**Trigger condition**: Only run this phase if the user explicitly confirms:
> "Yes, add findings to known-issues.md"

Do NOT auto-write to known-issues.md without confirmation.

**Criteria for a Known Issue entry:**
- The problem occurred more than once (this session or cross-session)
- It has P0 or P1 severity
- It is systemic (not a one-time mistake)

**Entry format:**
```markdown
## KI-NNN: [Problem Title]
- **Severity**: P0/P1/P2
- **Source**: retrospective
- **First seen**: YYYY-MM-DD
- **Last seen**: YYYY-MM-DD
- **Occurrences**: N
- **Status**: open / mitigated / resolved
- **Description**: [What happens and why it matters]
- **Root cause**: [Systemic reason]
- **Mitigation**: [Hook, skill, or process change that addresses it]
```

---

## Output Format

```markdown
# Retrospective Report — [Date]

## Compliance Score: [0-100]

[Score breakdown table]

## Evidence Summary
- Tasks completed: N
- Files modified: N
- Skills used: [list]
- Agents spawned: [list]

## Skill and Agent Analysis
[Findings]

## Coordination Review
[Findings]

## Lessons Learned
[2-5 specific lessons]

## Improvement Recommendations
[P0-P3 prioritized list]

## Automation Opportunities
[Candidates with ROI estimates]

## Known Issues Feed
[Pending user confirmation — or entries if confirmed]
```

---

## Anti-Patterns to Call Out

- **Generic reflections**: "We should communicate better" — unacceptable. Cite specific evidence.
- **Blame-oriented language**: Focus on process, not person. Never "you failed to" — always "the process lacked".
- **Action-free retrospective**: Every retro produces at least 1 actionable item.
- **Perfectionism trap**: 100% compliance is not the goal. Improvement trend matters.
- **Running without task history**: Halt immediately if no tasks were executed this session.
- **Auto-writing to known-issues.md**: Never without explicit user confirmation.
