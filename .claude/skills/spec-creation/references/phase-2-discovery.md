# Phase 2: Discovery (Requirements)

**Ziel**: Verstehen WAS der User will — informiert durch Code-Erkenntnisse aus Phase 1.

## Schritte

### 1. Anforderungen sammeln
```
Fragen an User (via AskUserQuestion):
- Was ist das Hauptziel dieses Features?
- Welche Nutzeraktionen sollen möglich sein?
- Gibt es Edge Cases die beachtet werden müssen?
- Was ist NICHT Teil des Features (Out of Scope)?
```

### 2. Akzeptanzkriterien definieren
```markdown
## Akzeptanzkriterien

- [ ] User kann [Aktion] ausführen
- [ ] Bei [Fehlerfall] erscheint [Meldung]
- [ ] [Validierung] verhindert [Problem]
```

### 3. Edge Cases systematisch abfragen
```python
AskUserQuestion(questions=[
    {
        "question": "Was passiert bei ungültiger Eingabe?",
        "header": "Edge Case",
        "options": [
            {"label": "Error Message anzeigen", "description": "Inline-Fehler unter dem Feld"},
            {"label": "Toast Notification", "description": "Temporäre Meldung oben rechts"},
            {"label": "Blockieren + Erklärung", "description": "Submit-Button disabled mit Tooltip"}
        ],
        "multiSelect": False
    },
    {
        "question": "Wie handhaben wir Duplikate?",
        "header": "Duplikat-Handling",
        "options": [
            {"label": "Ablehnen mit Fehler", "description": "'Existiert bereits'"},
            {"label": "Automatisch umbenennen", "description": "'Name (2)' generieren"},
            {"label": "Überschreiben mit Warnung", "description": "Bestätigung anfordern"}
        ],
        "multiSelect": False
    },
    {
        "question": "Was bei Netzwerk-/Server-Fehler?",
        "header": "Error Handling",
        "options": [
            {"label": "Retry mit Countdown", "description": "'Erneut versuchen in 5s'"},
            {"label": "Manueller Retry Button", "description": "User entscheidet"},
            {"label": "Offline-Queue", "description": "Später automatisch senden"}
        ],
        "multiSelect": False
    },
    {
        "question": "Gibt es Rate Limiting?",
        "header": "Security",
        "options": [
            {"label": "5 Versuche/Minute (Standard)", "description": "Empfohlen für Auth"},
            {"label": "10 Versuche/Minute (Locker)", "description": "Für unkritische Actions"},
            {"label": "Kein Limit (MVP)", "description": "Später nachrüsten"}
        ],
        "multiSelect": False
    }
])
```

**Standard Edge Cases Checklist:**
- [ ] Leere Eingabe / Pflichtfelder
- [ ] Zu lange Eingabe (max. Zeichenlimit)
- [ ] Ungültige Formate (Email, URL, Datum)
- [ ] Duplikate (bereits existierende Daten)
- [ ] Concurrent Access (mehrere User gleichzeitig)
- [ ] Netzwerkfehler / Timeout
- [ ] Berechtigungen (was wenn User kein Recht hat?)

### 4. Output erstellen
```
.specs/[feature-name]/requirements.md
```

### 5. AC Freeze: acceptance-criteria.yaml generieren

Nach User-Approval der Requirements werden die Akzeptanzkriterien in eine separate,
maschinenlesbare YAML-Datei extrahiert. Diese Datei ist der **Vertrag** — sie wird
nach Approval nicht mehr vom Agent geändert (nur durch explizites User-Approval).

```yaml
# .specs/[feature-name]/acceptance-criteria.yaml
# FROZEN after user approval — changes require explicit user confirmation

meta:
  feature: "[feature-name]"
  approved_by: user
  approved_at: "[ISO 8601]"
  source: "requirements.md"
  frozen: true  # QA reads this, agents must not modify

criteria:
  - id: AC-001
    title: "[Short descriptive title]"
    priority: MUST    # MUST | SHOULD | NICE
    criterion: "[What must be true]"
    verification_steps:
      - "[Step 1]"
      - "[Step 2]"
    automated: false
    test_command: null
    verdict: null       # Filled by QA — PASS | FAIL | SKIP
    evidence: null
    verified_by: null
```

**Rules:**
- Extract ALL AC-IDs from requirements.md into this file
- `verdict`, `evidence`, `verified_by` start as `null` — filled by QA post-implementation
- MUST criteria with `verdict: null` or `verdict: FAIL` → blocks merge
- SHOULD criteria with `verdict: FAIL` → warning, no block
- NICE criteria → informational only
- `frozen: true` signals to all agents: do not modify criteria, only fill verdicts

**Immutability Protocol:**
- After user approves spec → `acceptance-criteria.yaml` is generated
- Agent discovers new requirement during implementation? → Propose new AC-ID to user, don't modify existing ones
- User wants to change criteria? → Explicit approval required, old criteria preserved in changelog

## Requirements Template

```markdown
# Feature: [Name]

## Ziel
[1-2 Sätze was erreicht werden soll]

## User Stories
- Als [Rolle] möchte ich [Aktion], damit [Nutzen]

## Akzeptanzkriterien (MUST/SHOULD/NICE)

Schema: `.claude/skills/spec-creation/acceptance-criteria-schema.json`

| ID | Priority | Criterion |
|----|----------|-----------|
| AC-001 | MUST | [Blocker - muss erfüllt sein] |
| AC-002 | SHOULD | [Wichtig - Warning wenn nicht erfüllt] |
| AC-003 | NICE | [Optional - kein Einfluss auf Approval] |

**Priority Rules**:
- **MUST**: Validation FAILS if not met
- **SHOULD**: Warning logged, but approval possible
- **NICE**: No impact on validation

## Out of Scope
- [Was NICHT implementiert wird]

## Offene Fragen
- [Falls noch Klärungsbedarf]
```

## Phase 2.5: Code-Informed Questions

**Ziel**: Gezielte Fragen stellen, die auf Code-Erkenntnissen basieren.

**Warum diese Phase existiert**: Generische Fragen liefern generische Antworten. Code-informierte Fragen liefern präzise Architektur-Entscheidungen.

**Schritte**:

1. **Code-Findings auswerten** — Aus Phase 1 (Context) extrahieren:
   - Welche Patterns wurden gefunden?
   - Welche Technologie-Entscheidungen sind bereits getroffen?
   - Welche ähnlichen Features existieren?

2. **Gezielte Fragen formulieren** — Pro Code-Finding eine Entscheidungsfrage:
   - "Bestehendes [Pattern X] wiederverwenden oder bewusst anders?"
   - "Ähnliches Feature [Y] folgt [Approach] — konsistent bleiben?"
   - "[Dependency Z] unterstützt Feature direkt — nutzen oder eigene Lösung?"

3. **Entscheidungen dokumentieren** in requirements.md unter "## Architektur-Entscheidungen"

**Anti-Pattern**: Fragen stellen die der Code bereits beantwortet.
