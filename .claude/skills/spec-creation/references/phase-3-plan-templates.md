# Phase 3: Plan (Implementierungsplan)

**Ziel**: WIE wird implementiert.

## Schritte

1. **Subtasks definieren** — Zerlege Feature in atomare, testbare Einheiten mit logischer Reihenfolge
2. **Phasen gruppieren** — Backend/API → Frontend/UI → Integration → Tests
3. **Abhängigkeiten markieren** — Sequenzielle vs. parallelisierbare Tasks
4. **Output erstellen**: `.specs/[feature-name]/plan.md` + `.specs/[feature-name]/spec.json`

## Plan Template

```markdown
# Implementation Plan: [Feature Name]

## Phase 1: API Layer
- [ ] 1.1 POST /api/[endpoint] erstellen
- [ ] 1.2 Request/Response Types definieren
- [ ] 1.3 Validierung implementieren

## Phase 2: Frontend
- [ ] 2.1 [Component] Komponente erstellen
- [ ] 2.2 Form-Handling mit react-hook-form
- [ ] 2.3 API-Integration via useQuery

## Phase 3: State & Integration
- [ ] 3.1 Zustand Store erweitern
- [ ] 3.2 Navigation/Routing anpassen

## Phase 4: Testing & QA
- [ ] 4.1 Unit Tests für Komponenten
- [ ] 4.2 Integration Tests für API
- [ ] 4.3 E2E Test für Happy Path

## Abhängigkeiten
- 2.x benötigt 1.x (API muss zuerst existieren)
- 3.x kann parallel zu 2.x
- 4.x benötigt alle anderen Phasen
```

## spec.json Template

```json
{
  "feature": "feature-name",
  "created": "2026-01-11",
  "status": "approved",
  "phases": [
    {
      "name": "API Layer",
      "subtasks": [
        {
          "id": "1.1",
          "task": "POST /api/endpoint erstellen",
          "files": ["src/api/endpoint.ts"],
          "depends_on": []
        }
      ]
    }
  ],
  "acceptance_criteria": [
    "User kann sich einloggen",
    "Fehler werden angezeigt"
  ]
}
```
