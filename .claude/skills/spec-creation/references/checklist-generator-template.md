# Pre-Implementation Checklist Template

> Auto-generated from integration.md
> Created: {{DATE}}
> Source: .specs/{{FEATURE}}/integration.md

## Purpose

This checklist extracts **implicit requirements** from integration.md and converts them into **explicit tasks** for implementation.

## Extraction Rules

### 1. Required Interfaces → Implementation Tasks

**Pattern**: Each row in "Required Interfaces" table → 1 Task

**Template**:
```markdown
- [ ] **{{TASK_ID}}**: Implement `{{MODULE}}.{{FUNCTION}}()`
  - **Why**: {{PURPOSE}}
  - **DoD**: {{DEFINITION_OF_DONE}}
  - **Source**: integration.md:L{{LINE_NUMBER}}
```

**Example**:
```markdown
- [ ] **3.1**: Implement `questState.processEvent()`
  - **Why**: Process incoming quest events from eventSource
  - **DoD**: Events processed, state updated correctly
  - **Source**: integration.md:L15
```

---

### 2. Resource Lifecycle → Cleanup Tasks

**Pattern**: Each row in "Resource Lifecycle" table → 1 Cleanup Task

**Template**:
```markdown
- [ ] **{{TASK_ID}}**: Add cleanup for {{RESOURCE}} in {{DESTROY_WHEN}}
  - **Code**: {{CLEANUP_CODE}}
  - **DoD**: No resource leak when {{TRANSITION_EVENT}}
  - **Source**: integration.md:L{{LINE_NUMBER}}
```

**Example**:
```markdown
- [ ] **3.3**: Add RAF cleanup in `stopQuest()`
  - **Code**: `cancelAnimationFrame(rafId); rafId = null;`
  - **DoD**: No dangling timers after quest stop
  - **Source**: integration.md:L25
```

---

### 3. State Machine Transitions → Entry/Exit Tasks

**Pattern**: Each state with Entry/Exit Actions → 2 Tasks (Entry + Exit)

**Entry Task Template**:
```markdown
- [ ] **{{TASK_ID}}**: Implement {{STATE}} Entry Actions
  - **Actions**: {{ENTRY_ACTIONS}}
  - **DoD**: {{VERIFICATION_CRITERIA}}
  - **Source**: integration.md:L{{LINE_NUMBER}}
```

**Exit Task Template**:
```markdown
- [ ] **{{TASK_ID}}**: Implement {{STATE}} Exit Actions
  - **Actions**: {{EXIT_ACTIONS}}
  - **DoD**: Clean exit, no resource leaks
  - **Source**: integration.md:L{{LINE_NUMBER}}
```

**Example**:
```markdown
- [ ] **3.5**: Implement Live Mode Entry Actions
  - **Actions**: Connect WebSocket, init handlers
  - **DoD**: WebSocket connected when entering Live Mode
  - **Source**: integration.md:L12

- [ ] **3.6**: Implement Live Mode Exit Actions
  - **Actions**: Disconnect WS, null handlers, cleanup subscriptions
  - **DoD**: Clean exit, no resource leaks
  - **Source**: integration.md:L12
```

---

## Output Format (Append to tasks.md)

```markdown
---
## Auto-Generated Implementation Checklist
> Source: .specs/{{FEATURE}}/integration.md
> Generated: {{DATE}}

### Interface Implementation Tasks
{{INTERFACE_TASKS}}

### Cleanup Tasks
{{CLEANUP_TASKS}}

### State Transition Tasks
{{STATE_TRANSITION_TASKS}}

---
## Validation Checklist

- [ ] All "Required Interfaces" have corresponding tasks
- [ ] All "Resource Lifecycle" entries have cleanup tasks
- [ ] All State Machine states have Entry + Exit tasks
- [ ] All tasks have testable DoD (no vague "works well")
- [ ] All tasks link back to integration.md source line
```

---

## Validation Rules

| Check | Rule | Action if Failed |
|-------|------|------------------|
| **Completeness** | Every Required Interface → Task | Warning: "Missing task for {{FUNCTION}}" |
| **Cleanup Coverage** | Every Resource → Cleanup Task | Warning: "No cleanup for {{RESOURCE}}" |
| **DoD Quality** | DoD is testable (no vague terms) | Warning: "Vague DoD in Task {{ID}}" |
| **Source Links** | All tasks link to integration.md | Error: "Missing source link in Task {{ID}}" |

---

## Anti-Pattern Detection

| Anti-Pattern | Detection | Prevention |
|--------------|-----------|------------|
| **Implicit Requirements** | Function mentioned in integration.md but no task | Auto-generate task from Required Interfaces |
| **Forgotten Cleanup** | Resource created but no cleanup task | Auto-generate cleanup task from Resource Lifecycle |
| **Unclear DoD** | DoD contains "gut", "funktioniert", "okay" | Template enforces specific DoD format |
| **Missing Source** | Task has no integration.md reference | Template enforces Source field |

---

## Example Full Output

```markdown
---
## Auto-Generated Implementation Checklist
> Source: .specs/quest-demo-mode/integration.md
> Generated: 2026-02-15

### Interface Implementation Tasks

- [ ] **3.1**: Implement `questState.processEvent()`
  - **Why**: Process incoming quest events from eventSource
  - **DoD**: Events processed, state updated correctly
  - **Source**: integration.md:L15

- [ ] **3.2**: Implement `eventSource.connect()`
  - **Why**: Establish WebSocket connection on app init
  - **DoD**: Connection established, handlers registered
  - **Source**: integration.md:L16

- [ ] **3.3**: Implement `eventSource.disconnect()`
  - **Why**: Close WebSocket gracefully on app cleanup
  - **DoD**: Connection closed, no error logs
  - **Source**: integration.md:L17

### Cleanup Tasks

- [ ] **3.4**: Add RAF cleanup in `stopQuest()`
  - **Code**: `cancelAnimationFrame(rafId); rafId = null;`
  - **DoD**: No dangling timers after quest stop
  - **Source**: integration.md:L25

- [ ] **3.5**: Null WS handlers before reconnect
  - **Code**: `ws.onmessage = null; ws.onerror = null;`
  - **DoD**: Clean reconnection without duplicate handlers
  - **Source**: integration.md:L23

- [ ] **3.6**: Remove event listeners in `unmount()`
  - **Code**: `removeEventListener(); handler = null;`
  - **DoD**: No memory leak on component unmount
  - **Source**: integration.md:L27

### State Transition Tasks

- [ ] **3.7**: Implement Demo Mode Entry Actions
  - **Actions**: Start RAF timer, load mock data
  - **DoD**: RAF timer running, mock data loaded
  - **Source**: integration.md:L10

- [ ] **3.8**: Implement Demo Mode Exit Actions
  - **Actions**: Cancel RAF, cleanup timers, reset state
  - **DoD**: Clean exit, no resource leaks
  - **Source**: integration.md:L10

- [ ] **3.9**: Implement Live Mode Entry Actions
  - **Actions**: Connect WebSocket, init handlers
  - **DoD**: WebSocket connected when entering Live Mode
  - **Source**: integration.md:L12

- [ ] **3.10**: Implement Live Mode Exit Actions
  - **Actions**: Disconnect WS, null handlers, cleanup subscriptions
  - **DoD**: Clean exit, no resource leaks
  - **Source**: integration.md:L12

---
## Validation Checklist

- [x] All "Required Interfaces" have corresponding tasks (3.1-3.3)
- [x] All "Resource Lifecycle" entries have cleanup tasks (3.4-3.6)
- [x] All State Machine states have Entry + Exit tasks (3.7-3.10)
- [x] All tasks have testable DoD
- [x] All tasks link back to integration.md source line
```

---

## Implementation Flow

```
┌─────────────────────────────────────────┐
│ Phase 4: integration.md erstellt       │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│ Phase 5: Checklist Generator            │
│ ─────────────────────────────────────   │
│ Read integration.md                     │
│ Extract Required Interfaces             │
│ Extract Resource Lifecycle              │
│ Extract State Machine                   │
│ Generate Tasks (this template)          │
│ Validate Completeness                   │
│ Append to tasks.md                      │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│ tasks.md enthält EXPLIZITE Tasks        │
│ - 3.1: Implement processEvent()         │
│ - 3.2: Add cleanup in stopQuest()       │
│ - etc.                                  │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│ ralph-agents delegates these tasks      │
│ Developer-Agent kann Tasks nicht        │
│ "vergessen" (sind explizit in tasks.md) │
└─────────────────────────────────────────┘
```

---

## Usage in spec-creation Skill

**When to Run**: ALWAYS after Phase 4 (if integration.md was created)

**Steps**:
1. Read `.specs/[feature]/integration.md`
2. Parse tables (Required Interfaces, Resource Lifecycle, State Machine)
3. Apply extraction rules from this template
4. Generate tasks
5. Validate completeness
6. Append to `.specs/[feature]/tasks.md`

**Automation**: Could be implemented as:
- Manual step in Phase 5
- Automated hook after integration.md creation
- Part of spec.json generation

---

## ISC (Integration Success Criteria)

This checklist generator MUST ensure:

- ✅ **Zero Implicit Requirements**: Every interface → explicit task
- ✅ **Zero Forgotten Cleanup**: Every resource → cleanup task
- ✅ **Testable DoD**: No vague acceptance criteria
- ✅ **Traceability**: Every task links to integration.md source
- ✅ **Validation**: Completeness checks before task handoff

**Verification**:
```bash
# Count Required Interfaces
grep -c "^|" integration.md | tail -n +2

# Count generated tasks
grep -c "^\- \[ \]" tasks.md

# Should match (or be higher if multi-task per interface)
```
