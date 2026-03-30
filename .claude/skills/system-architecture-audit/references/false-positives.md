# Failure Modes & False Positives

Bevor ein Finding als Issue gemeldet wird, prüfe diese False-Positive-Checkliste:

| Finding | False Positive Check | Wenn ja → |
|---------|---------------------|-----------|
| Frontend DB-Write | Ist es ein Admin-Panel mit RLS? | WARNING statt CRITICAL |
| Frontend DB-Write | Ist es ein lokaler Draft-Save? | INFO (kein Issue) |
| Long Timeout >30s | Ist es ein File-Upload mit Progress-Bar? | INFO (erwartetes Verhalten) |
| Long Timeout >30s | Gibt es Retry + Exponential Backoff? | WARNING statt CRITICAL |
| Business Logic im Frontend | Ist es UI-State (Dark Mode, Sorting)? | INFO (kein Issue) |
| Missing Backend Validation | Ist der Endpoint intern/authenticated only? | WARNING statt CRITICAL |
| Hardcoded Config | Ist es ein Build-Time Constant (z.B. Version)? | INFO (kein Issue) |

---

## Mitigation bei echten Findings

| Issue | Sofort-Fix | Langfrist-Fix |
|-------|------------|---------------|
| Frontend DB-Write | RLS aktivieren | Refactor zu Backend-API |
| Long Sync Timeout | Loading-State + Cancel-Option | Async Queue + Realtime |
| Missing Idempotency | Disable Button after Click | Server-side Idempotency Key |
| Status im Frontend | - | State Machine im Backend |
