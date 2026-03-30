---
name: retrospective
description: Systematic reflection on Claude Code's orchestration process, skill usage, subagent coordination, and quality adherence. Analyzes CLAUDE.md compliance, generates compliance score (0-100), identifies missed skills/subagents, detects patterns, creates prioritized action items (P0-P3), identifies automation opportunities (hooks/skills/agents), confirms Self-Annealing status, and optionally captures reusable problem→fix pairs as searchable solution docs. Use when user says "retro", "retrospective", "review process", "how was the process", after completing moderate/complex tasks, after bug fixes > 30 min, before marking quality gates complete, or when process felt inefficient.
---

# Retrospective (Process Reflection)

> Systematic reflection on Claude Code's orchestration process, skill usage, subagent coordination, and quality adherence

## When to Use

**Trigger Situations**:
- After completing Moderate/Complex tasks (> 5 min)
- After bug fixes that took > 30 minutes
- When user explicitly requests retrospective ("retro", "how was the process?")
- Before marking Quality Gates as complete
- After using new skills/subagents for the first time
- When process felt inefficient or unclear

**Don't use when**:
- Trivial tasks (< 5 min)
- Simple conversations without implementation
- User just wants status update (not reflection)

---

## Prerequisites

**Required**:
- Task execution completed (or attempted)
- Access to [CLAUDE.md](../../CLAUDE.md)

**Optional**:
- Project-specific architecture.md
- Subagent execution logs
- Relevant skill documentation

---

## Dynamic Context (preloaded)

### Last Evidence Report
!`cat .claude/skills/retrospective/reports/evidence-report.json 2>/dev/null | head -30 || echo "No evidence report found"`

### Known Issues (for Phase 8 feed)
!`cat .claude/known-issues.md 2>/dev/null | head -30 || echo "No known-issues.md found"`

---

## Execution Flow (9 Phases)

### Phase 1: Evidence Collection
Gather objective data: conversation history, tools used, files modified, outcomes.

Read `references/analysis-schemas.md` for the Evidence Report Schema and script details.

```bash
node .claude/skills/retrospective/scripts/collect-evidence.js
```

### Phase 2: Orchestration Compliance Check
Verify adherence to CLAUDE.md rules across 4 dimensions: Critical Rules, Complexity Framework, Progressive Disclosure, Quality Gates.

Read `references/compliance-checks.md` for detailed checklists and the Compliance Report Schema.

```bash
node .claude/skills/retrospective/scripts/check-compliance.js
```

### Phase 3: Skill & Subagent Analysis
Evaluate tool selection: skills used/missed, subagents used/missed, appropriateness, value added.

Read `references/analysis-schemas.md` for the Tool Analysis Schema.

```bash
node .claude/skills/retrospective/scripts/analyze-tools.js
```

### Phase 4: Coordination Review
Evaluate multi-step and multi-agent coordination quality: handoff clarity, parallel conflict risks, context leanness, delegation appropriateness.

Read `references/analysis-schemas.md` for the Coordination Review Schema.

```bash
node .claude/skills/retrospective/scripts/review-coordination.js
```

### Phase 5: Lessons Learned
Extract insights: documentation gaps, recurring patterns (skill candidates), strategic assessment.

Read `references/analysis-schemas.md` for the Lessons Learned Schema.

```bash
node .claude/skills/retrospective/scripts/extract-lessons.js
```

### Phase 6: Improvement Recommendations
Categorize findings (well/better/wrong), prioritize (P0-P3), generate action items.

Read `references/improvement-framework.md` for priority definitions and action item categories.

### Phase 7: Automation Opportunities
Identify manual processes for automation as hooks, skills, or agents. Evaluate ROI.

Read `references/improvement-framework.md` for automation categories, ROI evaluation, and schema.

```bash
node .claude/skills/retrospective/scripts/analyze-automation.js
```

### Phase 8: Known Issues Feed
Surface P0/P1 recurring/systemic problems to known-issues.md. Only write on user confirmation.

Read `references/known-issues-feed.md` for the entry format and process.

### Phase 9: Solution Capture (Compound — Optional)

**Trigger question** (ask the user after Phase 8):
> "Was a reusable problem solved? (e.g. a bug pattern, config trick, workaround)"

If **no** → end retrospective as usual.

If **yes** → generate a solution doc at `docs/retrospectives/solution-{slug}.md` with this structure:

```yaml
---
problem: "Short problem description"
root_cause: "Why it happened"
solution: "What fixed it"
tags: [tag1, tag2, tag3]
confidence: verified|probable|experimental
date: YYYY-MM-DD
project: {project-name}
source: retrospective
---
```

Sections: **Problem** (symptoms), **Root Cause** (systemic issue), **Solution** (step-by-step, CLI commands if applicable), **Prevention** (how to avoid), **Known-Issues Candidate** (if a grep pattern exists, propose adding to `known-issues.md`).

**Known-Issues feedback loop**: If the solution contains a detectable grep pattern, propose adding it to `known-issues.md` for Layer 0 auto-detection — same approval flow as Phase 8 (user confirmation required before writing).

---

## Principles

1. **Evidence-Based Reflection** - Use factual data, not assumptions
2. **Blame-Free Analysis** - Focus on process, not "mistakes"
3. **Actionable Insights** - Every finding -> concrete improvement
4. **Pattern Recognition** - Identify recurring issues early
5. **Continuous Improvement** - Small iterations compound over time

**Anti-Patterns**:
- Generic reflections without specifics
- Blame-oriented without systemic analysis
- Identifying problems without recommendations
- Expecting 100% compliance on first try
- Reflection alone without execution

---

## Quick Start

```bash
# Full retrospective
node .claude/skills/retrospective/scripts/run-retrospective.js

# With options
node .claude/skills/retrospective/scripts/run-retrospective.js \
  --project=<name> --output-dir=docs/retrospectives

# Quick mode (skip detailed coordination review)
node .claude/skills/retrospective/scripts/run-retrospective.js --quick
```

---

## Report Output

Reports are saved to: `docs/retrospectives/DOC_Retrospective_[Project]_[Task]_FINAL_[Date].md`

Read `references/report-template.md` for the full report template.

Read `references/script-architecture.md` for details on all automation scripts.

Read `references/examples.md` for 4 worked examples (bug fix, quick retro, complex task, failed task).

---

## Related Skills

- [Skill Creator](../skill-creator/SKILL.md) - Create new skills from patterns
- [Post-Update Health Check](../post-update-health-check/SKILL.md) - Infrastructure validation

---

**Created**: 2026-01-03
**Last Updated**: 2026-03-25
**Version**: 2.1.0
**Status**: Production Ready

## Changelog

### v2.1.0 (2026-03-25)
- **Added**: Phase 9 - Solution Capture (Compound, optional) — generates `docs/retrospectives/solution-{slug}.md` for reusable problem→fix pairs
- **Updated**: Description to mention solution capture
- **Updated**: Phase count from 8 to 9
- **Adapted**: Replaced FK-specific paths with generic starter kit paths

### v2.0.0 (2026-03-19)
- **Sharded**: Moved detailed content to `references/` (6 files) for progressive disclosure
- **Fixed**: 3 broken skill references (skill-creator, post-update-health-check, removed deleted troubleshooting-doc)
- **Reduced**: SKILL.md from 1039 lines to ~160 lines

### v1.1.0 (2026-01-14)
- **Added**: Phase 7 - Automation Opportunities Analysis
- **Added**: Phase 8 - Known Issues Feed (was Self-Annealing Confirmation)
- **Updated**: Report template with Automation Opportunities and Known Issues sections
- **Updated**: Examples to show new phases in action
