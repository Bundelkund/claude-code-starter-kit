# Phase 5: Pre-Implementation Checklist (Spec→Tasks Bridge)

**Ziel**: Implizite Requirements aus integration.md in explizite Tasks umwandeln.

**Wann verwenden**:
- IMMER nach Phase 4 (Integration) wenn integration.md erstellt wurde
- Automatisch wenn Multi-Mode Feature vorliegt
- Verhindert "vergessene" Interface-Implementierungen

**Problem**:
```
integration.md: "questState.processEvent() required"
         ↓
Developer-Agent startet Implementation
         ↓
processEvent() fehlt (war nur implizit erwähnt)
```

**Lösung**:
```
integration.md → Checklist-Generator → explizite Tasks in tasks.md
```

## Schritte

1. **Required Interfaces → Tasks extrahieren** — Pro Zeile: Generiere Task "Implement [Function] in [Module]"
2. **Resource Lifecycle → Cleanup Tasks extrahieren** — Pro Zeile: Generiere Task "Add cleanup for [Resource] in [Destroy When]"
3. **State Machine Transitions → Entry/Exit Tasks** — Pro Zeile: Entry/Exit Actions als Tasks
4. **Tasks zu tasks.md hinzufügen**
5. **Validation** — Prüfe ob alle Required Interfaces als Tasks vorhanden

## Output Format (append to tasks.md)

```markdown
---
## Auto-Generated Implementation Checklist
> Source: .specs/[feature]/integration.md
> Generated: [Date]

### Interface Implementation Tasks
- [ ] **3.1**: Implement `questState.processEvent()`
  - **Why**: Process incoming quest events from eventSource
  - **DoD**: Events processed, state updated correctly
  - **Source**: integration.md:L15

- [ ] **3.2**: Implement `eventSource.connect()`
  - **Why**: Establish WebSocket connection on app init
  - **DoD**: Connection established, handlers registered
  - **Source**: integration.md:L16

### Cleanup Tasks
- [ ] **3.3**: Add RAF cleanup in `stopQuest()`
  - **Code**: `cancelAnimationFrame(rafId); rafId = null;`
  - **DoD**: No dangling timers after quest stop
  - **Source**: integration.md:L25

- [ ] **3.4**: Null WS handlers before reconnect
  - **Code**: `ws.onmessage = null; ws.onerror = null;`
  - **DoD**: Clean reconnection without duplicate handlers
  - **Source**: integration.md:L23

### State Transition Tasks
- [ ] **3.5**: Implement Live Mode Entry Actions
  - **Actions**: Connect WebSocket, init handlers
  - **DoD**: WebSocket connected when entering Live Mode
  - **Source**: integration.md:L12

- [ ] **3.6**: Implement Live Mode Exit Actions
  - **Actions**: Disconnect WS, null handlers, cleanup subscriptions
  - **DoD**: Clean exit, no resource leaks
  - **Source**: integration.md:L12
```

## Extraction Rules

| Source Section | Rule | Task Format |
|----------------|------|-------------|
| Required Interfaces | 1 Task pro Function | "Implement [Function] in [Module]" |
| Resource Lifecycle | 1 Task pro Cleanup | "Add cleanup for [Resource] in [Event]" |
| State Machine (Entry) | 1 Task pro State | "Implement [State] Entry Actions" |
| State Machine (Exit) | 1 Task pro State | "Implement [State] Exit Actions" |

## ISC (Integration Success Criteria)

```yaml
checks:
  - name: "All Required Interfaces haben Tasks"
    verify: "Jede Zeile in 'Required Interfaces' → mind. 1 Task"

  - name: "All Cleanup-Code wird in Tasks erwähnt"
    verify: "Jede Zeile in 'Resource Lifecycle' → mind. 1 Cleanup Task"

  - name: "Tasks haben Source-Links"
    verify: "Jeder Task zeigt auf integration.md:[Zeile]"

  - name: "DoD ist testbar"
    verify: "Keine vagen DoDs wie 'funktioniert gut'"
```

## Anti-Pattern Prevention

| Anti-Pattern | Wie verhindert |
|--------------|----------------|
| Implizite Requirements | Extraction Rules erzwingen explizite Tasks |
| "Vergessene" Interfaces | Validation prüft Vollständigkeit |
| Cleanup vergessen | Resource Lifecycle → automatische Cleanup Tasks |
| Unklare DoD | Template erzwingt spezifische DoD pro Task |
