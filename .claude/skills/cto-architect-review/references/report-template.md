# Audit Report Template

```markdown
# CTO Audit Report: [Repo-Name]

## Gesamtnote: [1-6] | Sigma-Level: [1-6]σ

### Standard-Regeln (1-4)

| Regel | Status | Verstoesse |
|-------|--------|------------|
| Git-Hygiene | | |
| Root-Directory | | |
| Werkzeug/Produkt | | |
| Over-Engineering | | |

### Lean Six Sigma Analyse (5-8)

| Regel | Waste-Typ | Findings | Impact |
|-------|-----------|----------|--------|
| Duplikat-Analyse | Over-production | X Duplikate | Y Zeilen redundant |
| Sharding-Potenzial | Motion | X Dateien >1000 Zeilen | ~Z% Token-Ersparnis |
| Dead Code & Removal Impact | Skills + Inventory | X ungenutzte Items, Y sicher entfernbar, Z Kaskaden | Tote Code-Last + Bereinigungsplan |
| Documentation Architecture | Motion/Inventory | X Ordner-Chaos, Y Projekte ohne INDEX.md, **CLAUDE.md Size: X/200 Zeilen** | Navigations-Overhead |
| Hidden Folders | Inventory | X versteckte Ordner nicht in .gitignore | Runtime-Artefakte im Repo |
| Empty/Cache Folders | Inventory | X leere/Cache Ordner | Unnoetige Dateien |
| Config Placement | Motion | X falsch platzierte Configs | Navigations-Overhead |
| Semantic Duplicates | Over-production | X semantisch aehnliche Ordner | Konsolidierungsbedarf |

### Duplikate gefunden

| Item A | Item B | Typ | Empfehlung |
|--------|--------|-----|------------|

### Sharding-Kandidaten

| Datei | Zeilen | H2-Sektionen | Sharding? | Ersparnis |
|-------|--------|--------------|-----------|-----------|

### Dead Code & Removal Impact (Regel 7)

#### Phase A: Unused Items
| Item | Typ | Konsumenten | Letzte Aenderung |
|------|-----|-------------|------------------|

#### Phase B: Dependency Graph
| Item | Import-Konsumenten | Config-Refs | Test-only? |
|------|-------------------|-------------|------------|

#### Phase C: Safe Removal Plan
| Schritt | Item | Impact | Kaskade |
|---------|------|--------|---------|

**Gesamt-Bereinigung:** X Dateien / Y Zeilen sicher entfernbar

### Documentation Architecture (Regel 8)

#### .claude/ Folder Chaos
| Ordner | Zweck erkennbar? | In CLAUDE.md? | Empfehlung |
|--------|------------------|---------------|------------|

#### Project Structure Consistency
| Projekt | INDEX.md | Planning | Size | Status |
|---------|----------|----------|------|--------|

#### CLAUDE.md Index Completeness
- Ordner in .claude/: N
- Referenzen in "Where to Look": M
- Fehlende Eintraege: [Liste]

### Runtime & Struktur Analyse (Regeln 9-12)

#### Hidden Folders (Regel 9)
| Hidden Folder | In .gitignore? | Typ | Empfehlung |
|---------------|----------------|-----|------------|

#### Empty/Cache Folders (Regel 10)
| Ordner | Typ | Groesse | Empfehlung |
|--------|-----|---------|------------|

#### Config Placement (Regel 11)
| Config-Datei | Aktueller Ort | Sollte sein | Empfehlung |
|--------------|---------------|-------------|------------|

#### Semantic Folder Duplicates (Regel 12)
| Semantische Gruppe | Ordner | Empfehlung |
|--------------------|--------|------------|

## Groesste Suenden (Top 3)
1. ...
2. ...
3. ...

## Action Plan (priorisiert)

### P0: Sofort (User-Entscheidung erforderlich)
- [ ] ...

### P1: Diese Woche
- [ ] ...

### P2: Naechster Sprint
- [ ] ...

### P3: Backlog
- [ ] ...
```
