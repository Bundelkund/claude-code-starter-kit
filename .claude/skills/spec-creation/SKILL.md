---
name: spec-creation
description: Create structured feature specifications before implementation. 5-phase pipeline (Context, Discovery, Code-Informed Questions, Plan, Integration + Checklist) ensures codebase analysis first, then informed requirements, and validated implementation plan. Use when starting new features, user says "spec erstellen", "requirements", "was genau", or before complex implementations.
---

# Spec Creation Pipeline

> Strukturierte Anforderungsanalyse vor der Implementierung

## Hierarchie

FEATURE-EBENE (per Skill erstellt):
└── .specs/[feature]/
    ├── context.md              # Phase 1: Was existiert
    ├── requirements.md         # Phase 2: Was will der User
    ├── acceptance-criteria.yaml # Phase 2: FROZEN
    ├── plan.md                 # Phase 3: Wie implementieren
    ├── spec.json               # Phase 3: Machine-readable
    └── integration.md          # Phase 4: Multi-Mode (optional)

**Workflow:**
1. User sagt: "Implementiere Feature X"
2. Spec-Creation erstellt: `.specs/feature-x/` mit Details
3. Nach Approval: Implementierung mit `/ralph-agents` oder `/build-with-agent-team`

---

## Wann verwenden?

**Verwende diesen Skill wenn**:
- Neues Feature implementiert werden soll (Moderate/Complex)
- User sagt "spec erstellen", "requirements klären", "was genau?"
- Requirements unklar oder mehrdeutig
- Existierender Code muss analysiert werden vor Implementierung

**NICHT verwenden für**:
- Quick Fixes (<5 min), klar definierte einfache Änderungen
- Reine Refactorings, Dokumentations-Updates

---

## Konzept

```
User: "Implementiere Feature X"
         ↓
    [MIT Spec Pipeline]
    Phase 1: Context → Was existiert?
    Phase 2: Discovery → Was genau? (informiert durch Code)
    Phase 2.5: Code-Informed Questions → Gezielte Architektur-Fragen
    Phase 3: Plan → Wie implementieren?
    Phase 4: Integration → Multi-Mode Features
    Phase 5: Checklist → Spec→Tasks Bridge (AUTO)
         ↓
    User approved Spec → Implementierung mit EXPLIZITEN Tasks
```

---

## Workflow (5 Phasen)

### Phase 1: Context (Codebase-Analyse)

Verstehen WAS bereits existiert — BEVOR Fragen gestellt werden. Output: `.specs/[feature]/context.md`

Read `references/phase-1-context.md` for detailed steps and template.

### Phase 2: Discovery (Requirements) + Phase 2.5: Code-Informed Questions

Verstehen WAS der User will, informiert durch Code. AC Freeze als YAML. Output: `.specs/[feature]/requirements.md` + `acceptance-criteria.yaml`

Read `references/phase-2-discovery.md` for edge case checklists, AC schema, immutability protocol, and requirements template.

### Phase 3: Plan (Implementierungsplan)

WIE wird implementiert. Output: `.specs/[feature]/plan.md` + `spec.json`

Read `references/phase-3-plan-templates.md` for plan and spec.json templates.

### Phase 4: Integration Requirements (Multi-Mode Features)

State-Transitions und Cross-Module Interfaces. Output: `.specs/[feature]/integration.md`

Read `references/phase-4-integration.md` for state machine, resource lifecycle, and integration templates.

### Phase 5: Pre-Implementation Checklist (Spec→Tasks Bridge)

Implizite Requirements aus integration.md in explizite Tasks umwandeln.

Read `references/phase-5-checklist-generator.md` for extraction rules, output format, and ISC checks.

---

## Verzeichnisstruktur

```
project/
├── .specs/
│   └── [feature-name]/
│       ├── context.md                 # Phase 1
│       ├── requirements.md            # Phase 2
│       ├── acceptance-criteria.yaml   # Phase 2 — FROZEN
│       ├── plan.md                    # Phase 3
│       ├── spec.json                  # Phase 3
│       └── integration.md            # Phase 4 (nur Multi-Mode)
```

---

## Prinzipien

1. **Spec Before Code** — Niemals implementieren ohne klare Requirements
2. **User Approval** — Spec wird VOR Implementierung bestätigt
3. **Living Document (with Frozen AC)** — Spec aktualisierbar, AC eingefroren
4. **Testable Criteria** — Jedes AC muss testbar sein
5. **Right-Sized Specs** — Simple (Phase 1-2), Standard (+Phase 3), Complex (all), Multi-Mode (+Phase 4)

## Anti-Patterns

- Spec überspringen, zu detaillierte Specs, Spec nicht updaten
- Ohne User-Approval implementieren, Akzeptanzkriterien vergessen

## Integration mit anderen Skills

| Skill | Integration |
|-------|-------------|
| `deep-review` | Scope Verification against declared files |
| `ralph-agents` | spec.json als Input für Feature-Orchestrierung |
| `build-with-agent-team` | Implementierung nach Spec-Approval |

---

## Changelog

- 2026-03-08: Phase reorder — Context before Discovery + Phase 2.5 (Code-Informed Questions)
- 2026-03-05: AC-Contract-Enforcement (acceptance-criteria.yaml, AC-Verdict Protocol)
- 2026-01-11: Initial version
