---
name: design-principles-audit
description: Audit module/class-level design quality against SOLID, Clean Architecture, and Coupling/Cohesion principles. Finds god files, dependency inversions, silent error swallowing, abstraction leaks. Language-agnostic (Python + TypeScript). Trigger "design audit", "SOLID check", "design principles", "coupling analysis", "code design review".
allowed-tools: Read, Grep, Glob, Bash(git:*), Bash(wc:*), Bash(find:*), Task
---

# Design Principles Audit

Analysiert Code-Design auf Modul/Klassen-Ebene gegen etablierte Design-Prinzipien.

**Abgrenzung zu anderen Review-Skills:**

| Skill | Ebene | Prueft |
|-------|-------|--------|
| `deep-review` | Diff (was hat sich geaendert) | Code-Qualitaet der Aenderung |
| `cto-architect-review` | Repo-Struktur | Ordner, Waste, Git-Hygiene |
| `system-architecture-audit` | System (Komponenten) | Frontend/Backend Grenzen, Async, Config |
| **`design-principles-audit`** | **Modul/Klasse** | **SOLID, Coupling, Error Boundaries, Abstractions** |

> **Origin (jobhunt 2026-03-02):** `structured_scouts.py` imported `Anthropic()` directly instead of using `llm_factory` — a Dependency Inversion violation. `crew.py` (1500+ LOC) mixed orchestration, agent creation, timing, and DB writes — a Single Responsibility violation. Neither `deep-review` nor `system-architecture-audit` caught these because they don't audit at the module design level.

---

## Severity Framework

| Severity | Kriterium | Automatische Zuordnung |
|----------|-----------|------------------------|
| CRITICAL | Actively causing bugs or blocking changes | God file >1000 LOC with circular deps |
| WARNING | Will cause problems at scale or during next change | Module imports >5 siblings, silent catches |
| INFO | Suboptimal but functional | Missing type hints, loose interface contracts |

---

## Decision Tree: Wo anfangen?

```
Welche Dimension zuerst pruefen?
|
+-- Codebase neu / unbekannt?
|   --> Start: Dim 1 (Single Responsibility) — Ueberblick ueber Groesse/Struktur
|       Dann: Dim 3 (Coupling)
|
+-- Bug durch falsche Abstraktion?
|   --> Start: Dim 2 (Dependency Direction)
|       Dann: Dim 6 (Abstraction Leakage)
|
+-- Fehler werden verschluckt?
|   --> Start: Dim 5 (Error Boundaries)
|       Dann: Dim 4 (Interface Contracts)
|
+-- Allgemeiner Audit?
    --> Vollstaendiger 6-Dimensionen-Audit
        Reihenfolge: 1 → 3 → 2 → 6 → 5 → 4
```

---

## Die 6 Audit-Dimensionen

| # | Dimension | Kern-Frage |
|---|-----------|------------|
| 1 | Single Responsibility | Hat jedes Modul genau EINE Verantwortung? |
| 2 | Dependency Direction | Fliessen Abhaengigkeiten nach innen zu Abstraktionen? |
| 3 | Coupling & Cohesion | Wie stark sind Module verkoppelt? |
| 4 | Interface Contracts | Sind Modul-Grenzen durch explizite Typen definiert? |
| 5 | Error Boundary Design | Werden Fehler an der richtigen Stelle behandelt? |
| 6 | Abstraction Leakage | Kennen hoehere Ebenen Details die sie nicht kennen sollten? |

Read `references/audit-dimensions.md` for detailed red/green patterns, code examples, and report output per dimension.

Read `references/grep-patterns.md` for all bash/grep commands organized by dimension.

---

## Quality Gates

Read `references/quality-gates.md` for the full quality gate matrix and report template.

**Gate-Ergebnis:**
- Alle Pass = Approved
- Mind. 1x Warn, kein Fail = Approved with Notes
- Mind. 1x Fail = Blocked until fixed

---

## Audit-Ablauf

### Schritt 1: Scope & Stack erkennen

```bash
# Welche Sprache/Framework?
find . -name "*.py" | head -1 && echo "Python"
find . -name "*.ts" -o -name "*.tsx" | head -1 && echo "TypeScript"

# Projekt-Groesse
find backend/ -name "*.py" | xargs wc -l 2>/dev/null | tail -1
find frontend/src/ -name "*.ts" -o -name "*.tsx" | xargs wc -l 2>/dev/null | tail -1
```

### Schritt 2: Fuer jede Dimension pruefen

Laufe die Grep-Patterns aus `references/grep-patterns.md`, bewerte nach Severity.

### Schritt 3: Report erstellen

Use template from `references/quality-gates.md`.

### Schritt 4: Known Issues Feed

After audit report, extract systemic findings for `.claude/known-issues.md`:

**What to extract**:
- CRITICAL findings from any dimension
- Patterns that appear across multiple dimensions (e.g., God File that also has Abstraction Leakage)

**Dedup**: Read `.claude/known-issues.md`, check H2 titles for existing entries.

**Present to user**:
> "Audit found N design principle violations. Add to known-issues.md?"

**Only write on explicit user confirmation.**

---

## Verwandte Skills

| Skill | Fokus | Zusammenspiel |
|-------|-------|---------------|
| `deep-review` | Diff-basierte Code-Qualitaet | Ergaenzt mit Design-Ebene |
| `system-architecture-audit` | System-Grenzen, Config | Ergaenzt mit Modul-Ebene |
| `cto-architect-review` | Repo-Struktur, Waste | Ergaenzt mit Code-Design |
| `/rethink` | Post-Implementation Reflection | Trigger nach diesem Audit |
| `/refactor` | Refactoring-Assistent | Umsetzung der Findings |

**Workflow-Integration:**

```
Neues Feature / Codebase-Uebernahme
        |
        v
  design-principles-audit
        |
   +----+----+--------+
   |         |         |
   v         v         v
  Pass     Warnings  Critical
   |         |         |
   v         v         v
 /commit  Fix+Retry  /rethink → Refactor
```

---

## Changelog

| Version | Datum | Aenderungen |
|---------|-------|-------------|
| 1.2.0 | 2026-03-19 | Sharded to references/: audit-dimensions.md, grep-patterns.md, quality-gates.md |
| 1.1.0 | 2026-03-02 | Ousterhout-Prinzipien: Deep Module Detection (Dim 1), Define Errors Out of Existence (Dim 5), 2 neue Quality Gates |
| 1.0.0 | 2026-03-02 | Initial Release — 6 Dimensionen, inspiriert durch jobhunt CrewAI Anthropic/OpenAI Migration Bug |
