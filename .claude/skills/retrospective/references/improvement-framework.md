# Improvement & Automation Framework

Detailed frameworks for Phase 6 (Improvement Recommendations) and Phase 7 (Automation Opportunities).

---

## Phase 6: Improvement Recommendations

### Categorize Findings

- **What went well**: Keep doing
- **What could be better**: Adjust approach
- **What went wrong**: Fix immediately

### Priority Levels

| Priority | Description | Example |
|----------|-------------|---------|
| **P0 (Critical)** | Breaks quality gates, violates CLAUDE.md rules | No plan for complex task |
| **P1 (High)** | Inefficient, wastes time/tokens | Missed skill opportunity |
| **P2 (Medium)** | Minor optimization opportunity | Could parallelize subagents |
| **P3 (Low)** | Nice-to-have refinement | Better naming convention |

### Action Item Categories

- **Orchestrator**: CLAUDE.md updates, new quality gates
- **Skills**: New skills to create, existing skills to update
- **Documentation**: Troubleshooting docs, lessons learned
- **Next task**: Specific changes to apply

---

## Phase 7: Automation Opportunities Analysis

### Manual Workflow Review

- Which repetitive steps were performed manually?
- Were there copy-paste patterns that could be templated?
- Were there validation steps that could be automated?
- Were there decision trees that follow predictable rules?

### Automation Categories

| Type | Description | Example |
|------|-------------|---------|
| **Hook** | Pre/Post tool validations, guardrails, automatic triggers | Validate imports after npm install |
| **Skill** | Reusable multi-step workflows, specialized knowledge | Generate changelog from commits |
| **Agent** | Complex autonomous tasks, parallel workstreams | Parallel linting + type-check |

### ROI Evaluation

| Factor | High | Medium | Low |
|--------|------|--------|-----|
| **Frequency** | Daily | Weekly | Monthly/rare |
| **Time Saved** | >15 min/occurrence | 5-15 min | <5 min |
| **Error Reduction** | Prevents critical bugs | Prevents minor issues | Cosmetic |
| **Implementation Effort** | <2 hours | 2-8 hours | >8 hours |

### Automation Opportunities Schema

```json
{
  "automation_candidates": [
    {
      "workflow_description": "string",
      "current_manual_steps": number,
      "automation_type": "hook|skill|agent",
      "trigger_pattern": "string",
      "frequency": "daily|weekly|monthly|rare",
      "time_saved_minutes": number,
      "error_reduction": "high|medium|low",
      "implementation_hours": number,
      "roi_score": "high|medium|low",
      "recommended_name": "string (kebab-case)",
      "notes": "string"
    }
  ],
  "automation_summary": {
    "total_candidates": number,
    "high_roi_count": number,
    "estimated_total_time_saved_per_month": number,
    "recommended_next_automation": "string"
  }
}
```

### Example Automation Candidates

| Workflow | Type | Trigger | ROI |
|----------|------|---------|-----|
| Validate imports after npm install | Hook | PostToolUse on `npm install` | High |
| Generate changelog from commits | Skill | User says "changelog" | Medium |
| Run tests after file changes in src/ | Hook | PostToolUse on Edit in src/ | High |
| Create PR description from commits | Skill | Before `gh pr create` | High |
| Parallel linting + type-check | Agent | Before commit | Medium |

**Script Support**:
```bash
node .claude/skills/retrospective/scripts/analyze-automation.js
```
