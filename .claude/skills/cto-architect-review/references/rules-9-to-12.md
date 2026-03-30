# Regeln 9-12: Runtime & Struktur Erweiterungen (v2.3)

## 9. Hidden Folders Check (Inventory Waste)

**Anti-Pattern:** Versteckte Ordner im Root die nicht in .gitignore sind und keinen dokumentierten Zweck haben:
- `.playwright-mcp/` - Runtime-Logs
- `.deepeval/` - Test-Framework Cache
- `.pytest_cache/` - Python Cache

**Erwartung:** Alle `.*/` Ordner im Root sind entweder:
1. In `.gitignore` (Runtime-Artefakte)
2. Dokumentiert mit klarem Zweck (wie `.claude/`, `.git/`)

**Analyse-Befehle (read-only):**
```bash
# Versteckte Ordner im Root auflisten
ls -d .*/ 2>/dev/null | grep -v "^\.\.$" | grep -v "^\.$"

# Pruefen welche NICHT in .gitignore sind
for dir in $(ls -d .*/ 2>/dev/null | grep -v "^\.\.$" | grep -v "^\.$"); do
  dir_name=$(basename "$dir")
  grep -q "^${dir_name}" .gitignore 2>/dev/null || echo "Nicht in .gitignore: $dir"
done

# Bekannte Runtime-Ordner identifizieren
ls -d .*/ 2>/dev/null | grep -E "(cache|tmp|log|mcp)$"
```

**Output im Report:**
| Hidden Folder | In .gitignore? | Bekannter Typ | Empfehlung |
|---------------|----------------|---------------|------------|

---

## 10. Empty/Cache Folder Detection (Inventory Waste)

**Anti-Pattern:** Leere Ordner oder offensichtliche Cache-Ordner die Platz verschwenden.

**Erwartung:** Keine leeren Ordner. Cache-Ordner in .gitignore.

**Analyse-Befehle (read-only):**
```bash
# Leere Ordner finden (max 3 Ebenen tief)
find . -maxdepth 3 -type d -empty 2>/dev/null | grep -v ".git"

# Typische Cache-Ordner-Namen finden
find . -maxdepth 3 -type d \( -name "*cache*" -o -name "*tmp*" -o -name "*.log" -o -name "__pycache__" -o -name "node_modules" \) 2>/dev/null | head -20

# Ordner-Groessen pruefen (kleinste zuerst = potenziell leer/unused)
du -sh */ .*/ 2>/dev/null | sort -h | head -10
```

---

## 11. Config & Doc Placement Check (Motion Waste)

**Anti-Pattern:** Konfigurationsdateien oder Orchestrierungs-Docs liegen am falschen Ort:
- `*-config.json` in `.claude/` statt im zugehoerigen Skill-Ordner
- Projekt-spezifische Configs im Root statt in einem dedizierten Projekt-Verzeichnis
- Orchestrierungs-Docs (HANDOVER-*, REVIEW-*, PLAN-*-REWRITE) in App-Repos statt in einer Knowledge Base

**Erwartung:** Dateien gehoeren zu ihrem Kontext:
- Skill-Configs → `.claude/skills/[skill-name]/config.json`
- Projekt-Configs → im jeweiligen Projekt-Verzeichnis
- Globale Configs → `.claude/` (nur wenn wirklich global)
- Orchestrierungs-Docs (Handovers, Session-Reviews, Agent-Pläne) → Knowledge Base oder dediziertes Planungs-Verzeichnis
- Design-Docs, README, CLAUDE.md → im App-Repo (Entwickler braucht sie)

**Analyse-Befehle (read-only):**
```bash
# Config-Dateien in .claude/ finden die zu Skills gehoeren koennten
for config in .claude/*-config.json .claude/*.config.json 2>/dev/null; do
  [ -f "$config" ] || continue
  skill_name=$(basename "$config" | sed 's/-config.json//' | sed 's/.config.json//')
  if [ -d ".claude/skills/$skill_name" ]; then
    echo "Falsch platziert: $config → .claude/skills/$skill_name/"
  fi
done

# Projekt-spezifische Dateien im Root finden
ls *.json 2>/dev/null | grep -v "package" | while read f; do
  echo "Projekt-Datei im Root? $f"
done

# Orchestrierungs-Docs in App-Repos finden (gehoeren in Knowledge Base)
ls *.md 2>/dev/null | grep -iE "(HANDOVER|REVIEW-|PLAN-.*REWRITE)" | while read f; do
  echo "Orchestrierungs-Doc im App-Repo: $f → gehoert in Knowledge Base"
done
```

---

## 12. Semantic Folder Duplicates (Over-production Waste)

**Anti-Pattern:** Ordner mit aehnlicher Semantik die konsolidiert werden sollten:
- `analysis/` + `reports/` → beide enthalten Analyse-Outputs
- `lib/` + `utils/` + `helpers/` → alle enthalten Utility-Code
- `archive/` + `backup/` + `old/` → alle enthalten alte Dateien

**Erwartung:** Ein Konzept, ein Ordner. Keine semantischen Duplikate.

**Analyse-Befehle (read-only):**
```bash
# Semantisch aehnliche Ordner in .claude/ finden
# Gruppe 1: Analyse-Outputs
ls -d .claude/*/ 2>/dev/null | grep -E "(analysis|reports|outputs)" | wc -l

# Gruppe 2: Utilities
ls -d .claude/*/ 2>/dev/null | grep -E "(lib|utils|helpers|common)" | wc -l

# Gruppe 3: Archiv
ls -d .claude/*/ 2>/dev/null | grep -E "(archive|backup|old|deprecated)" | wc -l

# Inhalt vergleichen (erste 5 Dateien)
echo "=== analysis/ ===" && ls .claude/analysis/ 2>/dev/null | head -5
echo "=== reports/ ===" && ls .claude/reports/ 2>/dev/null | head -5
```

**Konsolidierungs-Matrix:**
- `analysis/` + `reports/` → `reports/` (etablierter Name)
- `lib/` + `utils/` → `lib/` (Python-Konvention)
- `.claude/archive/` → dediziertes Archiv-Verzeichnis (Projekt-bezogen)
