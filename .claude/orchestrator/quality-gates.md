# Quality Gates for Complex Tasks

> MANDATORY for complex tasks (> 30 min). Optional for simpler work.

## All Quality Gates

### 1. Architecture Gate
- Repo-wide impact analyzed
- Architecture decisions documented

### 2. Planning Gate
- Plan Mode used (EnterPlanMode)
- Implementation plan documented
- User approved plan

### 3. Execution Gate
- TodoWrite used for tracking
- All todos marked completed
- No pending errors or blockers

### 4. Code Review Gate
- Code reviewer subagent executed
- Security issues addressed
- Code quality standards met

### 5. Testing Gate
- Test suite executed
- Pass rate >= 90%

### 6. Documentation Gate
- Troubleshooting doc created (if bug fix)
- Lessons learned documented (if new pattern)
- Project docs updated (if structure changed)

### 7. Integration Gate (project-specific)
- External system sync verified (if applicable)
- API contracts validated

### 8. Session Memory Gate (MANDATORY)
- Session state updated after task completion
- Key decisions and outcomes recorded

### 9. Retrospective Gate (OPTIONAL)
- Run after complex tasks when significant learnings occurred
- Generates compliance score and improvement recommendations

## Status Progression

```
Complex Task Identified
    | Architecture Analysis
    | Planning (Plan Mode)
    | Implementation (TodoWrite)
    | Code Review
    | Testing
    | Documentation
    | Integration Check
    | Session Memory Update (MANDATORY)
    | Retrospective (OPTIONAL)
    v
Task Complete
```

## If Any Gate Fails

- DO NOT mark task complete
- DO NOT create git commit
- Fix issues, re-run failed gate
- Document why gate failed
