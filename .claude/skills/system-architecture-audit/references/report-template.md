# Report Template & Known Issues Feed

## Audit Report Template

```markdown
# System Architecture Audit: [Projekt]

## Summary

| Dimension | Status | Issues |
|-----------|--------|--------|
| 1. Responsibility Distribution | FAIL | Frontend macht DB-Writes |
| 2. Timeout & Failure | WARN | 120s Timeout, kein Retry |
| 3. State Management | FAIL | Status-Übergänge im Frontend |
| 4. API Contract | WARN | Sync-Response nach langer Wartezeit |
| 5. Data Flow | FAIL | Frontend schreibt in 5 Tabellen |
| 6. Validation | WARN | Backend validiert nicht vollständig |
| 7. Configuration | PASS | ENV-Variablen genutzt |
| 8. Instrumentation | WARN | Langfuse inline in 5 Funktionen |

## Critical Issues (Must Fix)

### 1. Frontend DB-Writes
**Location:** `frontend/src/services/BlitzService.ts:91-106`
**Problem:** Frontend erstellt `applications` Record direkt
**Fix:** Move INSERT to Backend, Frontend only receives job_id

### 2. 120s Synchronous Wait
**Location:** `frontend/src/services/BlitzService.ts:203`
**Problem:** Frontend blockiert 2 Minuten auf Response
**Fix:** Fire-and-forget + Supabase Realtime Notification

## Recommended Architecture

[Diagramm oder Beschreibung der Ziel-Architektur]

## Migration Path

1. [ ] Backend-Endpoint für async Job-Start erstellen
2. [ ] Supabase Realtime Channel für Notifications
3. [ ] Frontend: Replace sync call with subscription
4. [ ] Remove direct DB-Writes from Frontend
5. [ ] Add Backend validation for profile data
```

---

## Known Issues Feed

After audit report, extract systemic findings for `.claude/known-issues.md`:

**What to extract**:
- All findings with CRITICAL severity
- Dimension failures (status = FAIL in summary table)

**Dedup**: Read `.claude/known-issues.md`, check H2 titles for existing entries.

**Present to user**:
> "Audit found N systemic architecture issues. Add to known-issues.md?"
> - KI-NNN: [Title] (CRITICAL, source: system-architecture-audit) — NEW

**Only write on explicit user confirmation.**

---

## Checkliste für neue Features

Vor Implementation eines Features mit Backend-Kommunikation:

- [ ] Wer erstellt DB-Records? → Backend
- [ ] Wer schreibt Ergebnisse? → Backend
- [ ] Wie lange kann es dauern? → Wenn >5s: async Pattern
- [ ] Was bei Failure? → Retry-Strategie definieren
- [ ] Frontend-Validierung UND Backend-Validierung?
- [ ] Konfigurierbare Werte in Config, nicht Code?
