# Analysis Schemas

Detailed schemas for Phase 1 (Evidence Collection), Phase 3 (Skill & Subagent Analysis), Phase 4 (Coordination Review), and Phase 5 (Lessons Learned).

---

## Phase 1: Evidence Report Schema

```json
{
  "task_description": "string",
  "start_time": "ISO 8601",
  "end_time": "ISO 8601",
  "duration_minutes": number,
  "complexity": "trivial|simple|moderate|complex",
  "tools_used": {
    "bash_commands": number,
    "files_read": number,
    "files_edited": number,
    "files_written": number,
    "todowrite_invocations": number,
    "subagents_spawned": [],
    "skills_invoked": []
  },
  "files_modified": [],
  "git_commits": [],
  "outcome": "success|partial|failed",
  "blockers_encountered": []
}
```

**Script Support**:
```bash
node .claude/skills/retrospective/scripts/collect-evidence.js
```

**Key Functions**:
- `parseConversation()` - Extract tool uses, file operations
- `calculateDuration()` - Time tracking
- `identifyOutcome()` - Success/partial/failed

---

## Phase 3: Tool Analysis Schema

### Skills

```json
{
  "skills": {
    "used": [
      {
        "skill_name": "string",
        "appropriate": boolean,
        "value_added": "high|medium|low",
        "notes": "string"
      }
    ],
    "missed_opportunities": [
      {
        "skill_name": "string",
        "why_relevant": "string",
        "impact_if_used": "high|medium|low"
      }
    ]
  }
}
```

### Subagents

```json
{
  "subagents": {
    "used": [
      {
        "subagent_type": "string",
        "appropriate": boolean,
        "value_added": "high|medium|low",
        "token_cost": number,
        "notes": "string"
      }
    ],
    "missed_opportunities": [
      {
        "subagent_type": "string",
        "why_relevant": "string",
        "impact_if_used": "high|medium|low"
      }
    ]
  },
  "recommendations": []
}
```

### Skill & Subagent Evaluation Checklist

**Skills**:
- Which skills were invoked? Were they appropriate?
- Were there matching patterns in `.claude/skills/INDEX.md`?
- Would a skill have made the process faster/better?

**Subagents**:
- Which subagents were spawned? Appropriate for complexity?
- Were subagents run in parallel when possible?
- Should Explore, code-reviewer, or mcp-specialist have been used?

**Script Support**:
```bash
node .claude/skills/retrospective/scripts/analyze-tools.js
```

---

## Phase 4: Coordination Review Schema

```json
{
  "agent_tasks_clear": boolean,
  "parallel_file_conflicts": boolean,
  "results_validated": boolean,
  "context_lean": boolean,
  "delegation_appropriate": boolean,
  "handoff_quality": {
    "clarity": "high|medium|low",
    "actionability": "high|medium|low",
    "accuracy": "high|medium|low"
  },
  "missed_opportunities": [],
  "recommendations": []
}
```

### Coordination Evaluation Checklist

- Were agents given clear, scoped tasks or vague requests?
- Did any agent modify files that another agent was also modifying? (Parallel file conflict risk)
- Were results from subagents validated before use?
- Was orchestrator context kept lean (progressive disclosure)?
- Were any tasks executed directly that should have been delegated?
- Was architecture.md (if present) loaded during implementation? Was it helpful?

**Script Support**:
```bash
node .claude/skills/retrospective/scripts/review-coordination.js
```

---

## Phase 5: Lessons Learned Schema

```json
{
  "documentation_used": [],
  "documentation_missing": [],
  "patterns_identified": [
    {
      "pattern": "string",
      "frequency": number,
      "skill_candidate": boolean
    }
  ],
  "strategic_assessment": {
    "has_plan": boolean,
    "has_hypothesis": boolean,
    "next_steps_clear": boolean,
    "recommended_next_steps": []
  },
  "documentation_actions": [
    {
      "type": "skill|troubleshooting|lesson-learned",
      "title": "string",
      "priority": "high|medium|low"
    }
  ]
}
```

### Lessons Learned Evaluation

- Review `docs/` - Was project documentation used?
- Review `docs/retrospectives/` - Are there relevant past lessons?
- Is this the 2nd-3rd time solving similar problem? Skill candidate?
- Are we following a plan or randomly searching?

**Script Support**:
```bash
node .claude/skills/retrospective/scripts/extract-lessons.js
```
