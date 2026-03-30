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
