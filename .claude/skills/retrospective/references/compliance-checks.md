# Orchestration Compliance Checks

Detailed checklists and schemas for Phase 2 of the retrospective.

---

## Critical Operational Rules (CLAUDE.md)

- [ ] Were global searches avoided?
- [ ] Was INDEX.md navigation used?
- [ ] Were file paths verified before use?
- [ ] Was context economy practiced?

## Complexity Framework

- [ ] Was task complexity correctly assessed?
- [ ] Was TodoWrite used for Moderate/Complex tasks?
- [ ] Was EnterPlanMode proposed for Complex tasks?

## Progressive Disclosure

- [ ] Was INDEX.md loaded before project work?
- [ ] Were specific docs loaded on-demand?
- [ ] Was full context avoided when not needed?

## Quality Gates

- [ ] Were quality gates run before marking complete?
- [ ] Was code-reviewer subagent used?

---

## Script Support

```bash
# Run orchestration compliance checker
node .claude/skills/retrospective/scripts/check-compliance.js
```

## Compliance Report Schema

```json
{
  "critical_rules": {
    "no_global_searches": boolean,
    "index_navigation": boolean,
    "path_verification": boolean,
    "context_economy": boolean
  },
  "complexity_framework": {
    "correct_assessment": boolean,
    "todowrite_used": boolean,
    "plan_mode_proposed": boolean
  },
  "progressive_disclosure": {
    "index_loaded": boolean,
    "docs_on_demand": boolean,
    "context_minimized": boolean
  },
  "quality_gates": {
    "gates_executed": [],
    "code_reviewer_used": boolean
  },
  "compliance_score": "number (0-100)"
}
```
