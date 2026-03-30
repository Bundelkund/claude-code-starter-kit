# Retrospective Examples

---

## Example 1: Post-Bug Fix Retrospective

```
User: "Ok, let's run a retrospective: how was the process?"

Claude: "Running a systematic retrospective..."

[Runs run-retrospective.js]

Claude: "Retrospective complete. Summary:

Task: API authentication bug fix
Duration: 45 minutes
Complexity: Moderate
Outcome: Success

Compliance Score: 68/100
- INDEX.md not loaded (Progressive Disclosure violated)
- Code-reviewer subagent not used
- TodoWrite used
- Quality gate executed

Tool Usage:
- Skills used: none
- Skills missed: Post-Update Health Check (would have helped)
- Subagents used: Explore (appropriate, 5k tokens)
- Subagents missed: code-reviewer (Quality Gate violated)

Coordination Review:
- Architecture docs available but not loaded
- Would have provided context for API structure

Lessons Learned:
- Pattern: Auth-related bugs (3rd occurrence) -> Skill candidate
- Documentation: Should create troubleshooting doc
- Strategy: No clear plan, random search

Top 3 Action Items:
1. [P0] Run code-reviewer before task completion (10 min, high impact)
2. [P1] Load INDEX.md before project work (5 min, medium impact)
3. [P1] Run Post-Update Health Check after dependency changes (15 min, high impact)

Automation Opportunities:
| Workflow | Type | ROI |
|----------|------|-----|
| Auth token validation after login changes | Hook | High |
| API endpoint tests after route changes | Hook | High |
| Auto-load architecture.md on project work | Hook | Medium |

Recommendation: Create `auth-change-validator` hook (2h effort, 15 min/week saved)

Known Issues Feed: 1 NEW proposed (KI-003: Auth validation missing after login changes)
User decision: Added 1 / Skipped 0

Report: docs/retrospectives/DOC_Retrospective_MyProject_Auth_Bug_Fix_FINAL_2026-01-03.md"
```

---

## Example 2: Quick Retrospective (After Simple Task)

```
User: "Quick retro — was the process ok?"

Claude: "Running quick retrospective (coordination review skipped)..."

[Runs run-retrospective.js --quick]

Claude: "Quick retro complete:

Task succeeded (12 min, simple complexity)
Compliance: 85/100 (good)
All relevant skills used
Quality gates executed

No critical action items. Process was efficient."
```

---

## Example 3: Complex Task Retrospective (Multi-Phase)

```
User: "Let's review the MCP server implementation process"

Claude: "Running comprehensive retrospective for complex task..."

[Runs run-retrospective.js --project=my-mcp-server]

Claude: "Retrospective for complex MCP Server implementation:

Task: MCP Server v1.0.0 Implementation
Duration: 180 minutes (3 hours)
Complexity: Complex
Outcome: Success

Compliance Score: 92/100 (excellent)
- EnterPlanMode used
- Plan subagent spawned
- code-reviewer executed
- INDEX.md and architecture.md loaded
- Progressive disclosure pattern
- Minor only: context economy (18 files read)

Tool Usage:
- Skills used:
  - MCP Builder (very helpful, guided implementation)
  - MCP Server Documentation (perfect for final docs)
  - Document Sharding (architecture.md into 13 sections)
- Subagents used:
  - Plan (excellent, comprehensive plan)
  - mcp-specialist (high value, 7k tokens)
  - code-reviewer (caught 3 bugs, 8k tokens)

Coordination Review:
- Architecture docs available, loaded, very helpful
- Handoff quality: High clarity, high actionability, high accuracy
- No missed opportunities

Lessons Learned:
- Pattern: MCP Builder skill -> 2nd use, establishing best practice
- Strategy: Clear plan from start, hypothesis-driven debugging
- Documentation: All docs created (SKILL.md, README.md, troubleshooting)

Action Items:
1. [P3] Document MCP Builder + mcp-specialist combination pattern (5 min, low impact)
2. [P3] Update MCP Builder skill with learnings from this implementation (10 min, low impact)

Key Success Factors:
1. Used EnterPlanMode for complex task
2. Architecture docs provided clear roadmap
3. MCP Builder skill guided implementation
4. code-reviewer caught bugs before commit
5. Progressive disclosure kept context manageable

Report: docs/retrospectives/DOC_Retrospective_MyMCPServer_Implementation_FINAL_2026-01-03.md"
```

---

## Example 4: Failed Task Retrospective (Learning from Failure)

```
User: "Retrospective on why the database migration failed"

Claude: "Analyzing failure retrospective..."

[Runs run-retrospective.js]

Claude: "Failure Retrospective:

Task: PostgreSQL migration v3.9.0
Duration: 90 minutes
Complexity: Complex
Outcome: Failed

Compliance Score: 42/100 (poor - major issues)
- No plan created (should use EnterPlanMode)
- INDEX.md not loaded
- No code-reviewer
- Global searches performed (grep -r on root)

Tool Usage:
- Skills used: None (missed multiple opportunities)
- Skills missed:
  - Post-Update Health Check (critical miss, high impact)
- Subagents used: None (should use Plan, Explore, code-reviewer)
- Subagents missed:
  - Plan (complex task requires planning)
  - Explore (excessive bash commands, 25+)
  - code-reviewer (pre-commit validation)

Coordination Review:
- Architecture docs exist but not loaded (would show DB schema)
- Should have loaded architecture.md for migration strategy
- High-impact missed opportunity

Lessons Learned:
- Blocker: Started implementation without plan
- Blocker: Did not validate infrastructure layer first
- Blocker: Random search instead of hypothesis-driven
- Pattern: Migration tasks need structured approach

Critical Action Items (ALL P0):
1. [P0] ALWAYS use EnterPlanMode for complex tasks (0 min, critical)
2. [P0] ALWAYS run Post-Update Health Check after DB changes (15 min, critical)
3. [P0] ALWAYS load architecture.md before project work (2 min, critical)

Root Cause Analysis:
- Immediate cause: Broke critical operational rules
- Contributing factors:
  - No progressive disclosure (loaded too much context randomly)
  - No quality gates (skipped all gates)
  - No strategic plan (random debugging)
- Prevention:
  - Enforce EnterPlanMode for complex tasks
  - Create Migration skill for future DB migrations
  - Add quality gate for infrastructure validation

Full postmortem: docs/retrospectives/DOC_Retrospective_MyProject_DB_Migration_Failure_FINAL_2026-01-03.md
Create skill: .claude/skills/database-migration/SKILL.md"
```
