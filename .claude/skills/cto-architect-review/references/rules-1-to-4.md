# Regeln 1-4: Standard-Pruefungen

## 1. Git-Hygiene Regel

**Anti-Pattern:** Dateinamen enthalten Versionen, Zeitstempel oder Status:
- `_v2`, `_v3`, `_FINAL`, `_WIP`
- `2025-12-24`, `backup_`, `old_`

**Erwartung:** Dateinamen sind statisch (z.B. `architecture.md`). Die Historie wird ausschliesslich ueber Git verwaltet.

**Pruefung:**
```bash
find . -type f \( -name "*_v[0-9]*" -o -name "*_FINAL*" -o -name "*_WIP*" -o -name "*backup*" -o -name "*[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]*" \)
```

## 2. Root-Directory Regel

**Anti-Pattern:** Hauptverzeichnis ist "zugemuellt" mit Skripten, Markdown-Files und Configs.

**Erwartung:**
- Code gehoert nach `/src`
- Doku gehoert nach `/docs`
- Hilfs-Skripte gehoeren nach `/scripts` oder `/bin`
- Im Root liegen NUR: `README.md`, `.gitignore`, `package.json`, Top-Level-Configs

**Pruefung:**
```bash
ls -la | grep -E "\.(md|sh|py|js)$" | grep -v README
```

## 3. Trennung von Werkzeug und Produkt

**Anti-Pattern:** Persoenliche IDE-Settings oder KI-Gedaechtnisse sind mit Source-Code vermischt:
- `.obsidian/`, `.vscode/`, `.idea/`
- `.claude/`, `.gemini/`, `.cursor/`

**Erwartung:** Alles, was nicht zum *Build* der Software noetig ist, gehoert in `.gitignore` oder in einen expliziten `tooling/` Ordner.

**Pruefung:** Inhalt von `.gitignore` analysieren.

## 4. Over-Engineering Pruefung

**Anti-Pattern:** Mehr Meta-Dokumentation ueber das System als eigentlicher Code. Komplexe Orchestrierungs-Frameworks fuer einfache Aufgaben.

**Erwartung:** Pragmatismus. "Keep it simple".

**Pruefung:**
```bash
# Verhaeltnis Doku zu Code
find . -name "*.md" | wc -l
find . -name "*.ts" -o -name "*.js" -o -name "*.py" | wc -l
```
