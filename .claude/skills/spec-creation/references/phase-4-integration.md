# Phase 4: Integration Requirements (Multi-Mode Features)

**Ziel**: State-Transitions und Cross-Module Interfaces explizit machen.

**Wann verwenden**:
- Feature hat mehrere Modi (Demo/Live, Edit/View, etc.)
- State-Machine mit Entry/Exit Actions
- Cross-Module Kommunikation (processEvent, callbacks, etc.)
- Resource Lifecycle Management (WebSocket, Timers, Handlers)

## Schritte

1. **State-Machine identifizieren** — Alle Modi/Zustände auflisten
2. **Transitions definieren** — Entry Actions, Exit Actions, Cleanup-Code pro Zustand
3. **Required Interfaces dokumentieren** — Welche Funktionen muss Modul A bereitstellen, damit Modul B funktioniert?
4. **Resource Lifecycle planen** — Pro Ressource: Wann erstellt, wann zerstört, wie aufräumen
5. **Output erstellen (nur bei Multi-Mode Features)**: `.specs/[feature-name]/integration.md`

## integration.md Template

```markdown
# Integration Requirements: [Feature Name]

## State Machine

| State | Entry Actions | Exit Actions |
|-------|--------------|--------------|
| Demo Mode | Start RAF timer, load mock data | Cancel RAF, cleanup timers, reset state |
| Live Mode | Connect WebSocket, init handlers | Disconnect WS, null handlers, cleanup subscriptions |
| Edit Mode | Lock UI, backup state | Unlock UI, validate changes |

## Required Interfaces

| Module | Function | Called By | Purpose |
|--------|----------|-----------|---------|
| questState | processEvent() | eventSource | Process incoming quest events |
| eventSource | connect() | App init | Establish WebSocket connection |
| eventSource | disconnect() | App cleanup | Close WebSocket gracefully |

## Resource Lifecycle

| Resource | Create When | Destroy When | Cleanup Code |
|----------|-------------|--------------|--------------|
| WebSocket | Live Mode Entry | Live Mode Exit | `ws.close(); ws = null;` |
| RAF Timer | Demo Start | Demo Stop | `cancelAnimationFrame(rafId); rafId = null;` |
| Event Listeners | Component Mount | Component Unmount | `removeEventListener(); handler = null;` |

## Integration Tests Required

- [ ] Transition: Demo → Live (cleanup verified)
- [ ] Transition: Live → Demo (reconnect verified)
- [ ] Resource Leak: No dangling timers after mode switch
- [ ] Interface Contract: processEvent() called with correct payload
```

**Conditional Phase 4**: Generate `integration.md` ONLY if feature has multiple modes/states, state-machine transitions, cross-module function calls, or resource lifecycle management.
