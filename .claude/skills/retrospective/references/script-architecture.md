# Script Architecture

Documentation for the retrospective automation scripts.

---

## collect-evidence.js

**Purpose**: Parse conversation history to extract factual evidence

**Input**: Conversation history (stdin or file)
**Output**: evidence-report.json

**Key Functions**:
- `parseConversation()` - Extract tool uses, file operations
- `calculateDuration()` - Time tracking
- `identifyOutcome()` - Success/partial/failed

---

## check-compliance.js

**Purpose**: Verify adherence to CLAUDE.md rules and orchestrator patterns

**Input**: evidence-report.json, CLAUDE.md, orchestrator/*.md
**Output**: compliance-report.json

**Key Functions**:
- `checkCriticalRules()` - Validate operational rules
- `assessComplexity()` - Check complexity framework
- `validateDisclosure()` - Progressive disclosure check
- `auditQualityGates()` - Quality gate compliance
- `calculateScore()` - 0-100 compliance score

---

## analyze-tools.js

**Purpose**: Evaluate skill and subagent selection/usage

**Input**: evidence-report.json, .claude/skills/INDEX.md, .claude/agents/*.md
**Output**: tool-analysis.json

**Key Functions**:
- `matchSkillPatterns()` - Find relevant skills in registry
- `assessSubagentFit()` - Check if subagent was appropriate
- `identifyMissed()` - Find missed opportunities
- `calculateValue()` - High/medium/low value assessment

---

## review-coordination.js

**Purpose**: Analyze multi-step and multi-agent coordination effectiveness

**Input**: evidence-report.json, [project]/architecture.md (if available)
**Output**: coordination-review.json

**Key Functions**:
- `checkTaskClarity()` - Were agent tasks clearly scoped?
- `detectFileConflicts()` - Parallel agent file conflict risk
- `assessHandoff()` - Quality of handoffs between agents
- `evaluateDelegation()` - Appropriate vs. missed delegation

---

## extract-lessons.js

**Purpose**: Identify patterns, generate lessons learned, assess strategy

**Input**: evidence-report.json, compliance-report.json, tool-analysis.json, docs/retrospectives/*.md
**Output**: lessons-learned.json

**Key Functions**:
- `findDocumentation()` - What was used/missing
- `detectPatterns()` - Recurring issues
- `assessStrategy()` - Plan vs. random search
- `generateInsights()` - Actionable lessons

---

## recommend-improvements.js

**Purpose**: Generate prioritized action items

**Input**: All previous reports (*.json)
**Output**: improvements.json, retrospective-report.md (full report)

**Key Functions**:
- `categorizeFindings()` - Well/better/wrong
- `prioritizeActions()` - P0/P1/P2/P3
- `estimateImpact()` - High/medium/low
- `generateReport()` - Markdown output

---

## Master Script: run-retrospective.js

**Purpose**: Orchestrate all scripts in sequence

**Usage**:
```bash
# Full retrospective
node .claude/skills/retrospective/scripts/run-retrospective.js

# With options
node .claude/skills/retrospective/scripts/run-retrospective.js \
  --project=myproject \
  --conversation-file=conversation.json \
  --output-dir=docs/retrospectives

# Quick mode (skip detailed coordination review)
node .claude/skills/retrospective/scripts/run-retrospective.js --quick
```

**Output Files**:
- `reports/evidence-report.json`
- `reports/compliance-report.json`
- `reports/tool-analysis.json`
- `reports/coordination-review.json`
- `reports/lessons-learned.json`
- `reports/improvements.json`
- `docs/retrospectives/DOC_Retrospective_[Project]_[Task]_FINAL_[Date].md`
