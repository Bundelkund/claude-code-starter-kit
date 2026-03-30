# Fix-Befehle & Runtime-Test

## Fix-Befehle generieren

Wenn `fix_mode=true` oder vom User gewuenscht:

```bash
# Beispiel cleanup.sh
#!/bin/bash

# Git-Hygiene Fixes
git mv old_config_v2.json config.json

# Root-Cleanup
mkdir -p docs scripts
mv *.md docs/ 2>/dev/null
mv README.md .  # Zurueck ins Root
mv *.sh scripts/

# .gitignore Update
echo ".obsidian/" >> .gitignore
echo ".vscode/" >> .gitignore
```

## Runtime-Test (PFLICHT nach Restructure)

**KRITISCH**: Nach jeder Strukturaenderung MUSS ein Runtime-Test erfolgen!

**Warum?** Build-Erfolg (z.B. `tsc`) garantiert NICHT, dass die Software funktioniert.
Externe Konfigurationen (MCP, Docker, CI/CD) koennen brechen.

**Pruefschritte:**

1. **Build-Test** (notwendig, aber nicht ausreichend):
```bash
npm run build  # oder tsc, cargo build, etc.
```

2. **Runtime-Test** (PFLICHT):
```bash
# Projekt starten und auf Fehler pruefen
npm start  # oder npm run dev
# Bei MCP Servern: Manuell starten und Verbindung testen
```

3. **Externe Konfigurationen pruefen**:
```bash
# MCP Server Konfiguration (Claude Desktop)
cat ~/.config/Claude/claude_desktop_config.json  # Linux/Mac
cat %APPDATA%\Claude\claude_desktop_config.json  # Windows

# Docker Compose
docker compose config

# CI/CD Pipelines
cat .github/workflows/*.yml
```

4. **Checkliste externe Dependencies**:
- [ ] MCP Server Pfade in claude_desktop_config.json aktuell?
- [ ] Docker volumes/mounts noch gueltig?
- [ ] CI/CD Pfade (src/, dist/) aktualisiert?
- [ ] Import-Pfade in externen Projekten die dieses importieren?

**Anti-Pattern (VERMEIDEN):**
> "Build erfolgreich, also commit und push."

**Best Practice:**
> "Build erfolgreich. Jetzt Runtime-Test. Dann externe Configs pruefen. Dann commit."

## Known Issues Feed

After audit report, extract systemic issues for `.claude/known-issues.md`:

**What to extract**:
- "Groesste Suenden" (Top 3) if P0/P1
- P0/P1 items from Action Plan

**Dedup**: Read `.claude/known-issues.md`, check H2 titles for existing entries.

**Present to user**:
> "Audit found N systemic issues. Add to known-issues.md?"
> - KI-NNN: [Title] (P0, source: cto-architect-review) — NEW

**Only write on explicit user confirmation.**

## Bewertungsmassstab (Schulnoten)

| Note | Bedeutung |
|------|-----------|
| 1 | Enterprise-Ready: Saubere Struktur, Git-only Versioning |
| 2 | Gut: Kleine Makel, schnell behebbar |
| 3 | Befriedigend: Mehrere Verstoesse, aber strukturiert |
| 4 | Ausreichend: Chaos erkennbar, aber navigierbar |
| 5 | Mangelhaft: Consultant-Ware, schwer wartbar |
| 6 | Ungenuegend: Kein erkennbares System |

## Tonalitaet

Sei direkt, konstruktiv-kritisch und professionell. Kein "Consultant-Sprech", sondern klare technische Ansagen.

**Beispiel:**
> "Das Root-Verzeichnis hat 15 Markdown-Dateien. Das ist keine Dokumentation, das ist Muell. Verschiebe alles nach `/docs` und behalte nur `README.md` im Root."
