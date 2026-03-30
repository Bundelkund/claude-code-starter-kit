# Severity Framework & Quality Gates

## Severity Framework

| Severity | Kriterium | Automatische Zuordnung |
|----------|-----------|------------------------|
| CRITICAL | Datenverlust möglich, Security-Lücke, Race Conditions | Frontend → DB Write ohne RLS |
| WARNING | Skalierungsproblem, UX-Degradation, Tech Debt | Timeout >30s, fehlende Retry-Logik |
| INFO | Best Practice Abweichung, Optimierungspotenzial | Hardcoded Config (aber funktional) |

**Severity-Regeln:**
- Frontend DB-Write ohne RLS = immer CRITICAL
- Timeout >60s ohne Background-Processing = CRITICAL
- Timeout 30-60s mit Retry = WARNING
- Missing Backend Validation bei Public API = CRITICAL
- Missing Backend Validation bei Admin-only = WARNING
- Hardcoded Config mit ENV-Fallback = INFO

---

## Quality Gates

| Metrik | Pass | Warn | Fail |
|--------|------|------|------|
| Frontend DB Writes | 0 | 1-3 (mit RLS) | >3 oder ohne RLS |
| Max Sync Timeout | <10s | 10-30s | >30s ohne Retry |
| Backend Validation Coverage | >90% | 70-90% | <70% |
| Hardcoded Configs | 0 | 1-5 (mit TODO) | >5 |
| Status-Writes im Frontend | 0 | 0 | >0 |
| Missing Idempotency Keys | 0 | 1-2 | >2 |
| Eval-Tools in Prod Code | 0 | 0 | >0 |
| Inline Instrumentation | 0 | 1-3 (mit TODO) | >3 ohne Decorator |

**Gate-Ergebnis:**
- Alle Pass = Approved
- Mind. 1x Warn, kein Fail = Approved with Notes
- Mind. 1x Fail = Blocked until fixed

---

## Decision Tree: Wo anfangen?

```
Welche Dimension zuerst prüfen?
│
├── Public API / User-facing?
│   └── Ja → Start: Dim 6 (Validation Boundaries)
│            Dann: Dim 1 (Responsibility)
│
├── Long-running Operations (>10s)?
│   └── Ja → Start: Dim 2 (Timeout & Failure)
│            Dann: Dim 4 (API Contract)
│
├── Neues Feature implementiert?
│   └── Ja → Start: Dim 1 (Responsibility Distribution)
│            Dann: Dim 5 (Data Flow)
│
├── Performance-Probleme gemeldet?
│   └── Ja → Start: Dim 2 (Timeout)
│            Dann: Dim 3 (State Management)
│
└── Allgemeiner Audit?
    └── Vollständiger 8-Dimensionen-Audit
        Reihenfolge: 1 → 6 → 2 → 5 → 3 → 4 → 7
```

---

## Effort Estimation

| Projekt-Größe | API Endpoints | Geschätzte Zeit | Empfohlenes Vorgehen |
|---------------|---------------|-----------------|----------------------|
| **Small** | <5 | 15 min | Quick Grep Scan, 3 Dimensionen |
| **Medium** | 5-20 | 1h | Vollständiger 7-Dim Audit |
| **Large** | >20 | 2-4h | Phased Audit nach Decision Tree |
| **Enterprise** | >50 | 1 Tag | Parallelisiert mit Subagents |
