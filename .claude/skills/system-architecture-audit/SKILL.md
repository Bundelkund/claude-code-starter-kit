---
name: system-architecture-audit
description: Audit system architecture for responsibility distribution, async patterns, frontend/backend boundaries, and instrumentation coupling. Finds issues like "Frontend macht DB-Writes", "120s sync waits", or "DeepEval in Production Code". Trigger "system audit", "architecture audit", "responsibility audit", "async audit", "frontend backend check", "tooling boundaries", "langfuse audit", "instrumentation check".
allowed-tools: Read, Grep, Glob, Bash(git:*), Task
---

# System Architecture Audit

Analysiert System-Architektur auf Ebene der Komponenten-Verantwortlichkeiten.

**Inspiration:** Kamran's Code Review (2026-02-19) - identifizierte Architektur-Probleme die kein Code-Review findet.

**Kern-Frage:** "Wer ist wofür verantwortlich - und ist das die richtige Verteilung?"

---

## Wann verwenden

| Szenario | deep-review | system-architecture-audit |
|----------|-------------|---------------------------|
| Code-Qualität prüfen | Yes | |
| PR vor Merge | Yes | |
| Frontend/Backend Grenzen | | Yes |
| Async vs. Sync Patterns | | Yes |
| Nach Feature-Implementation | | Yes |
| Vor größerem Refactoring | | Yes |

---

## Die 10 Audit-Dimensionen

| # | Dimension | Kern-Frage |
|---|-----------|------------|
| 1 | **Responsibility Distribution** | Wer ist für welche Verantwortung zuständig? |
| 2 | **Timeout & Failure Handling** | Was passiert bei 60s+ oder Failure? |
| 3 | **State Management Location** | Wo ist die Single Source of Truth für Status? |
| 4 | **API Contract Symmetry** | Request/Response/Notification symmetrisch? |
| 5 | **Data Flow Direction** | Fließen Daten in die richtige Richtung? |
| 5b | Data Flow Completeness | Hat jede Tabelle Writer UND Reader? Sync bei Duplikaten? |
| 5c | **Endpoint-Caller-Match** | Hat jeder Backend-Endpoint einen Frontend-Caller und umgekehrt? |
| 6 | **Validation Boundaries** | Wo wird validiert — und ist das sicher? |
| 7 | **Configuration vs. Code** | Hardcoded oder konfigurierbar? |
| 7a | Config Source Consistency | Stimmen mehrere Config-Quellen überein? |
| 7b | External Reference Validity | Sind Model-IDs, Packages, Images noch gültig? |
| 7c | Migration Completeness | Nutzen ALLE Code-Pfade das neue System? |
| 8 | **Instrumentation & Tooling** | Tools sauber von Business Logic getrennt? |
| 9 | **Route-Navigation-Consistency** | Ist jede Frontend-Route von der Navigation erreichbar? |

Read `references/audit-dimensions.md` for detailed red flags, green patterns, and grep patterns per dimension.

For **Dimension 5b (Data Flow Completeness)**: Run `references/data-flow-scanner.sh <repo-path>` to auto-detect table read/write patterns. Generate `DATA_FLOWS.md` as audit artefact.
For **Dimension 5c (Endpoint-Caller-Match)**: Match backend routes vs frontend API calls to find orphan endpoints.
For **Dimension 9 (Route-Navigation-Consistency)**: Match `<Route>` definitions vs `<Link>`/`navigate()` targets.

---

## Dynamic Context (vorgeladen)

### Project Manifest
!`cat package.json 2>/dev/null | head -25 || cat pubspec.yaml 2>/dev/null | head -15 || echo "No manifest found"`

### Component Structure
!`ls -d */ 2>/dev/null || echo "No subdirectories"`

### Source Layout
!`ls -d src/*/ 2>/dev/null || ls -d app/*/ 2>/dev/null || echo "No src/ or app/ directory"`

---

## Execution Flow

### Schritt 1: Scope definieren

Die Komponentenstruktur oben ist bereits geladen. Vertiefe mit:
```bash
# Wie kommunizieren sie?
grep -rn "fetch\|axios\|supabase" frontend/src/ | head -20
```

### Schritt 2: Severity & Quality Gates laden

Read `references/severity-and-quality-gates.md` for severity framework, quality gate thresholds, decision tree (which dimension first), and effort estimation.

### Schritt 3: Dimensionen prüfen

Read `references/audit-dimensions.md` and run grep patterns for each relevant dimension.

### Schritt 4: False Positives prüfen

Read `references/false-positives.md` before reporting findings — check each finding against the false-positive checklist.

### Schritt 5: Report erstellen

Read `references/report-template.md` for the report format, known issues feed process, and new feature checklist.

### Schritt 6 (optional): Automation

Read `references/automation-script.md` for the CI/CD integration script.

---

## Verwandte Skills

| Skill | Fokus | Zusammenspiel |
|-------|-------|---------------|
| `deep-review` | Code-Qualität | Ergänzt mit System-Ebene |
| `cto-architect-review` | Datei-Struktur | Ergänzt mit Laufzeit-Architektur |
| `supabase-schema-audit` | DB-Schema | Prüft RLS für Frontend-Access |

**Workflow-Integration:**

```
Feature fertig → system-architecture-audit
                        │
         ┌──────────────┼──────────────┐
         ↓              ↓              ↓
      Pass           Warnings       Critical
         │              │              │
         ↓              ↓              ↓
      /commit      Fix + Retry    Fix + Re-audit
```

| Nach diesem Audit | Nächster Skill | Zweck |
|-------------------|----------------|-------|
| Critical gefunden | `cto-architect-review` | Architektur-Redesign planen |
| API Contract Issues | `supabase-schema-audit` | DB-Level prüfen |
| Validation Gaps | `qa-agent` | Test-Coverage erhöhen |
| Vor Refactoring | `worktree-isolation` | Sicheres Arbeiten |
| Nach Fixes | `deep-review` | Code-Qualität der Fixes |

---

## External References

| Topic | Resource | Relevanz |
|-------|----------|----------|
| Config Management | [The Twelve-Factor App](https://12factor.net/config) | Dim 7 |
| API Design | [Google API Design Guide](https://cloud.google.com/apis/design) | Dim 4 |
| Async Patterns | [Microsoft Async Best Practices](https://docs.microsoft.com/en-us/azure/architecture/best-practices/api-design) | Dim 2 |
| State Machines | [XState Documentation](https://xstate.js.org/) | Dim 3 |
| Supabase RLS | [Supabase RLS Guide](https://supabase.com/docs/guides/auth/row-level-security) | Dim 1, 5 |

---

## Origin Story

Dieser Skill entstand aus Kamran's Code Review (2026-02-19), der folgende Probleme identifizierte die kein automatisierter Review fand:

1. Frontend ist für DB-Verwaltung zuständig
2. 120s synchrones Warten auf Backend
3. Kein Fire-and-Forget Pattern
4. Status-Übergänge im Frontend statt Backend

**Lesson Learned:** Code-Reviews prüfen Code-Qualität, aber nicht System-Design-Entscheidungen.

---

## Changelog

| Version | Datum | Änderungen |
|---------|-------|------------|
| 4.0.0 | 2026-03-27 | +Dim 5b: Data Flow Completeness. +data-flow-scanner.sh. +DATA_FLOWS.md artefact. Origin: WonderApply dual-profile-system bug. |
| 3.0.0 | 2026-03-19 | Sharded to references/ — SKILL.md lean, details in 5 reference files |
| 2.0.0 | 2026-02-19 | Severity Framework, Decision Tree, Quality Gates, Automation Script, False Positives, External References |
| 1.0.0 | 2026-02-19 | Initial Release basierend auf Kamran's Review |
