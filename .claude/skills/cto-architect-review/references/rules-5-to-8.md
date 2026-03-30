# Regeln 5-8: Lean Six Sigma Erweiterungen

> **WICHTIG:** Dieser Skill ist READ-ONLY. Er analysiert und erstellt einen Action Plan.
> Aenderungen werden NICHT automatisch durchgefuehrt - der User entscheidet was umgesetzt wird.

## 5. Duplikat-Analyse (Over-production Waste)

**Anti-Pattern:** Gleiche Funktionalitaet existiert mehrfach:
- Identische Skills UND Commands fuer dieselbe Aufgabe
- Agents die dasselbe tun wie Skills
- Copy-Paste Code-Bloecke

**Erwartung:** Eine Funktion, ein Ort. DRY-Prinzip.

**Analyse-Befehle (read-only):**
```bash
# Commands vs Skills Namen vergleichen
ls .claude/commands/*.md 2>/dev/null | xargs -I{} basename {} .md
ls .claude/skills/*/SKILL.md 2>/dev/null | xargs -I{} dirname {} | xargs -I{} basename {}

# Funktionsnamen-Duplikate finden
grep -rh "^def \|^function " --include="*.py" --include="*.ts" | head -50
```

**Output im Report:**
- Liste der Duplikat-Paare mit Pfaden
- Klassifizierung: Identisch / Ueberlappend / Komplementaer
- Empfehlung: Welches behalten, welches loeschen

## 6. Sharding-Potenzial (Motion Waste)

**Anti-Pattern:** Riesige Dateien (>1000 Zeilen) die komplett geladen werden.

**Erwartung:** Progressive Disclosure - nur laden was gebraucht wird.

**Analyse-Befehle (read-only):**
```bash
# Grosse Dateien finden (nur zaehlen, nichts aendern)
find . -name "*.md" -exec wc -l {} + 2>/dev/null | sort -rn | head -10

# H2-Struktur pruefen (Sharding-Eignung)
grep "^## " [DATEI] | wc -l
```

**Output im Report:**
- Tabelle: Datei | Zeilen | H2-Sektionen | Sharding sinnvoll?
- Token-Ersparnis-Schaetzung pro Datei
- Priorisierung nach Zugriffshaeufigkeit

## 7. Dead Code & Removal Impact Analysis (Skills + Inventory Waste)

**Anti-Pattern:** Code der existiert aber nie ausgefuehrt wird — und niemand weiss ob man ihn loeschen kann.

**Erwartung:** Jeder Code hat einen Zweck und wird genutzt. Ungenutzter Code hat eine dokumentierte Entfernung-Strategie.

**3 Phasen:**

### Phase A: Discovery — Was ist ungenutzt?

**Schritt 1: Automatisierte Tools (PFLICHT)**

> **PFLICHT, nicht optional.** knip/vulture sind die primaere Discovery-Methode.
> Wenn das Tool nicht installiert ist, `npx knip` installiert es automatisch.
> Nur wenn knip/vulture technisch nicht ausfuehrbar sind (z.B. kein Node/Python), darf auf rein manuelle Analyse zurueckgefallen werden — mit Begruendung im Report.

| Sprache | Tool | Befehl | Findet |
|---------|------|--------|--------|
| JS/TS | [knip](https://github.com/webpro-nl/knip) | `npx knip` | Unused files, exports, dependencies, types |
| Python | [vulture](https://github.com/jendrikseipp/vulture) | `vulture . --min-confidence 80` | Unused functions, variables, imports, classes |

```bash
# JS/TS Projekte: knip (PFLICHT — praeziser als manuelle Grep-Suche)
npx knip --reporter compact

# Python Projekte: vulture (PFLICHT — findet unreachable code)
# Falls nicht installiert: pip install vulture
vulture . --min-confidence 80 --exclude "test_*,*_test.py,conftest.py"
```

**Wenn knip/vulture uebersprungen wird, MUSS der Report enthalten:**
- Grund warum das Tool nicht lief (z.B. "kein Node.js im Repo")
- Expliziter Hinweis: "Automatisierte Dead-Code-Analyse wurde NICHT durchgefuehrt"

> **Hinweis:** knip/vulture ersetzen NICHT die manuelle Analyse unten, sondern ergaenzen sie.
> Manuelle Checks bleiben noetig fuer: Hooks, Skills-Registry, Config-Referenzen, dynamische Imports.

**Schritt 1b: Tool-Output interpretieren (PFLICHT)**

Roher knip/vulture-Output ist NICHT der Audit-Report. Jedes Finding muss durch 3 Pruefschritte:

```bash
# 1. Alter pruefen: Wann wurde die Datei zuletzt geaendert?
git log -1 --format="%ai %s" -- PATH_TO_FILE

# 2. Echte Konsumenten zaehlen (knip zeigt 0, aber stimmt das?)
grep -rn "COMPONENT_NAME" --include="*.ts" --include="*.tsx" src/ | grep -v "COMPONENT_NAME.tsx"

# 3. Planungs-Referenzen pruefen (ist es fuer spaeter geplant?)
grep -r "COMPONENT_NAME" .plan/ ROADMAP.md docs/ 2>/dev/null
```

**Interpretations-Matrix fuer knip/vulture Findings:**

| knip/vulture sagt | Pruefschritt | Moegliches Ergebnis |
|-------------------|-------------|---------------------|
| Unused file | `git log` → Erstellt im MVP-Commit, nie integriert | SAFE — MVP-Ueberrest, loeschen |
| Unused file | `git log` → Kuerzlich erstellt (<1 Woche) | FALSE POSITIVE — evtl. WIP |
| Unused file | `grep` → Wird von anderer unused file importiert | KASKADE — beide zusammen loeschen |
| Unused file | Aehnlicher Name existiert (z.B. ProfileSummary vs ProfileSummaryCard) | SAFE — ersetzt durch neuere Version |
| Unused dependency | `grep` im src/ findet Nutzung | FALSE POSITIVE — knip irrt (dynamischer Import?) |
| Unused dependency | `@types/X` aber `X` wird genutzt | SAFE — neuere Packages shippen eigene Types |
| Unused dependency | PostCSS/Build-Plugin nicht in Config | SAFE — Config nutzt Alternative |
| Unused export | Type/Interface nur intern genutzt | SAFE — `export` entfernen, nicht die Datei |
| Unused export | Error-Klasse/Utility ohne Consumer | LOW — behalten wenn defensiv sinnvoll |
| vulture: unused function | `confidence < 80` | SKIP — zu viele False Positives |
| vulture: unused import | In `__init__.py` fuer Re-Export | FALSE POSITIVE — Public API Pattern |

**Kaskaden-Erkennung (knip-spezifisch):**

Wenn knip mehrere Dateien meldet, pruefen ob sie eine Abhaengigkeitskette bilden:

```bash
# Fuer jede unused file: Wer importiert sie?
grep -rn "import.*FROM_FILE" --include="*.ts" --include="*.tsx" src/
# Wenn der einzige Importeur AUCH unused ist → Kaskade
# Reihenfolge: Leaves zuerst loeschen, dann pruefen ob neue Leaves entstehen
```

**Output-Format nach Interpretation:**

| Item | knip/vulture Kategorie | Pruefung | Score | Aktion |
|------|----------------------|----------|-------|--------|
| ComponentX.tsx | Unused file | 0 Imports, MVP-Commit, >2 Tage alt | SAFE | Loeschen |
| useHookY.ts | Unused file | Nur von ComponentX importiert (auch unused) | SAFE (Kaskade) | Mit ComponentX loeschen |
| @types/lib | Unused dep | lib selbst wird genutzt, Types bundled | SAFE | `npm uninstall @types/lib` |
| ApiError | Unused export | Defensive Klasse, kein Consumer | LOW | Export behalten, ggf. spaeter |
| newFeature.tsx | Unused file | Erstellt gestern, in .plan/ referenziert | FALSE POSITIVE | Behalten (WIP) |

**Schritt 2: Manuelle Checks (ergaenzend)**

```bash
# Hooks: Registriert vs Vorhanden vergleichen
grep "hooks" .claude/settings.json
ls .claude/hooks/*.py 2>/dev/null

# Exported functions ohne Aufrufer finden (TypeScript)
grep -rn "^export " --include="*.ts" --include="*.tsx" src/ | while read line; do
  func=$(echo "$line" | grep -oP "export (function|const|class) \K\w+")
  [ -z "$func" ] && continue
  count=$(grep -r "$func" --include="*.ts" --include="*.tsx" src/ | wc -l)
  [ "$count" -le 1 ] && echo "0 consumers: $line"
done

# Python: Definierte Funktionen ohne Aufrufer
grep -rn "^def " --include="*.py" src/ backend/ | while read line; do
  func=$(echo "$line" | grep -oP "def \K\w+")
  [ -z "$func" ] && continue
  count=$(grep -r "$func" --include="*.py" src/ backend/ | wc -l)
  [ "$count" -le 1 ] && echo "0 consumers: $line"
done

# Dateien mit 0 Importen (Code-Inseln)
for f in $(find src/ -name "*.ts" -o -name "*.py" 2>/dev/null); do
  basename_no_ext=$(basename "$f" | sed 's/\.[^.]*$//')
  count=$(grep -r "$basename_no_ext" --include="*.ts" --include="*.py" src/ backend/ | grep -v "$(basename $f)" | wc -l)
  [ "$count" -eq 0 ] && echo "Code-Insel: $f"
done

# Skills: SKILL.md vorhanden aber nicht in INDEX.md referenziert
for skill_dir in .claude/skills/*/; do
  skill_name=$(basename "$skill_dir")
  grep -q "$skill_name" .claude/skills/INDEX.md 2>/dev/null || echo "Nicht in INDEX: $skill_name"
done
```

### Phase B: Dependency Tracing — Wer haengt davon ab?

Fuer jedes in Phase A gefundene Item:

```bash
# Import-Graph: Wer importiert dieses Modul?
grep -rn "import.*MODULE_NAME\|from.*MODULE_NAME\|require.*MODULE_NAME" \
  --include="*.ts" --include="*.tsx" --include="*.py" --include="*.js" .

# Call-Graph: Wer ruft diese Funktion auf?
grep -rn "FUNCTION_NAME(" --include="*.ts" --include="*.tsx" --include="*.py" . \
  | grep -v "def FUNCTION_NAME\|function FUNCTION_NAME\|export.*FUNCTION_NAME"

# Config-Referenzen: Wird es in Configs referenziert?
grep -rn "MODULE_NAME\|FUNCTION_NAME" \
  --include="*.json" --include="*.yaml" --include="*.yml" --include="*.toml" .

# Dynamische Referenzen: String-basierte Aufrufe (schwerer zu finden)
grep -rn "'MODULE_NAME'\|\"MODULE_NAME\"" --include="*.py" --include="*.ts" .

# Test-only Referenzen: Wird es NUR in Tests genutzt?
consumers=$(grep -r "MODULE_NAME" --include="*.ts" --include="*.py" . | grep -v "test\|spec\|__test__" | wc -l)
test_refs=$(grep -r "MODULE_NAME" --include="*.ts" --include="*.py" . | grep -E "test|spec|__test__" | wc -l)
echo "Production consumers: $consumers, Test-only refs: $test_refs"
```

**Dependency-Klassifizierung:**

| Typ | Bedeutung | Entfernbar? |
|-----|-----------|-------------|
| **Leaf** (0 Konsumenten) | Niemand importiert/ruft auf | Ja, sofort sicher |
| **Test-only** (nur Test-Refs) | Nur in Tests genutzt, nicht in Production | Ja, mit zugehoerigen Tests |
| **Single-consumer** (1 Konsument) | Genau 1 Stelle nutzt es | Ja, nach Inline/Refactor |
| **Multi-consumer** (2+ Konsumenten) | Mehrere Stellen nutzen es | Nur nach Migration aller Konsumenten |
| **Config-referenced** (in YAML/JSON) | Dynamisch referenziert (CLI, Routing, etc.) | Vorsicht: Grep findet nicht alle Aufrufe |
| **Entry-point** (main, CLI, API route) | Einstiegspunkt — wird nicht importiert, aber ausgefuehrt | Nicht entfernen (falsch-positiv) |

### Phase C: Removal Impact & Safe Order

**Impact-Scoring:**

| Score | Kriterium | Aktion |
|-------|-----------|--------|
| **SAFE** | 0 Konsumenten, kein Entry-point, kein Config-Ref | Sofort loeschbar |
| **LOW** | Test-only oder Single-consumer | Loeschbar nach kleinem Refactor |
| **MEDIUM** | 2-5 Konsumenten, alle im selben Modul | Loeschbar nach Modul-Refactor |
| **HIGH** | 5+ Konsumenten oder Config-referenced | Migrationsplan noetig |
| **FALSE POSITIVE** | Entry-point, CLI command, API route handler | Nicht entfernen |

**Safe Removal Order (Leaf-First):**

```
1. Loesche SAFE items (Leaves ohne Abhaengigkeiten)
2. Pruefe ob dadurch neue Leaves entstehen (Kaskaden-Effekt)
3. Loesche neue SAFE items
4. Wiederhole bis keine neuen Leaves entstehen
5. LOW items: Inline single-consumer, dann loeschen
6. MEDIUM/HIGH: In Action Plan als separates Refactoring-Ticket
```

**Analyse-Befehle fuer Kaskaden (read-only):**
```bash
# Nach Entfernung von MODULE_A: Wird MODULE_B zum Leaf?
# Zaehle Konsumenten von MODULE_B OHNE MODULE_A
grep -r "MODULE_B" --include="*.ts" --include="*.py" . \
  | grep -v "MODULE_A" | grep -v "test\|spec" | wc -l
# Wenn 0 → MODULE_B ist jetzt auch ein Leaf
```

**Output im Report:**

| Item | Typ | Konsumenten | Impact | Kaskade | Empfehlung |
|------|-----|-------------|--------|---------|------------|
| utils/old-parser.py | Modul | 0 | SAFE | - | Sofort loeschen |
| hooks/draft-check.py | Hook (nicht registriert) | 0 | SAFE | - | Aktivieren oder loeschen |
| lib/legacy-api.ts | Modul | 1 (service.ts) | LOW | service.ts wird Leaf? Nein (3 andere Importe) | Inline in service.ts |
| helpers/format.py | Modul | 4 | MEDIUM | - | Refactoring-Ticket |
| routes/health.ts | API Route | 0 Importe | FALSE POSITIVE | - | Behalten (Entry-point) |

**Kaskaden-Visualisierung:**
```
utils/old-parser.py (SAFE, loeschen)
  └→ macht lib/parser-helpers.py zum Leaf (SAFE)
       └→ macht types/parser-types.ts zum Leaf (SAFE)
           └→ keine weiteren Kaskaden
= 3 Dateien sicher entfernbar in Reihenfolge
```

**Relevanz-Bewertung:**

| Signal | Bedeutung |
|--------|-----------|
| Letzte Aenderung >6 Monate | Wahrscheinlich veraltet |
| Letzte Aenderung >12 Monate + 0 Konsumenten | Fast sicher tot |
| Aktive Aenderungen + 0 Konsumenten | Code-Insel: wird entwickelt aber nie integriert |
| In .plan/ oder ROADMAP referenziert | Geplant fuer zukuenftige Nutzung — Backlog, nicht loeschen |

```bash
# Letzte Aenderung pro verdaechtiger Datei
git log -1 --format="%ai %s" -- PATH_TO_FILE

# Aenderungsfrequenz (wie oft wurde es in den letzten 6 Monaten angefasst?)
git log --since="6 months ago" --oneline -- PATH_TO_FILE | wc -l

# Ist es in Planungsdokumenten referenziert?
grep -r "MODULE_NAME" .plan/ ROADMAP.md docs/ 2>/dev/null
```

## 7b. Feature-Flag & Env-Var Leichen (Inventory Waste)

> **Neu in v2.6.** Anti-Pattern: Analytics, Events, Dashboard als Feature-Code ohne Nutzer. Kein Review fragte "wird dieses Feature benutzt?", nur "ist dieser Code gut?".

**Anti-Pattern:** Env-Vars oder Feature-Flags die definiert aber nie abgefragt werden, oder abgefragt aber nie auf `true` gesetzt werden.

**Erwartung:** Jede Env-Var und jeder Feature-Flag hat mindestens einen Consumer im Code UND einen definierten Wert in `.env` / `.env.example`.

**Analyse-Befehle (read-only):**
```bash
# Schritt 1: Alle definierten Env-Vars sammeln
grep -rh "^[A-Z_]*=" .env .env.example .env.production 2>/dev/null | cut -d= -f1 | sort -u > /tmp/defined_vars.txt

# Schritt 2: Alle referenzierten Env-Vars sammeln
grep -roh "process\.env\.\([A-Z_]*\)\|os\.getenv(\"\([A-Z_]*\)\"\)\|os\.environ\[.\([A-Z_]*\).\]" \
  --include="*.ts" --include="*.tsx" --include="*.py" --include="*.js" . 2>/dev/null \
  | grep -oP "[A-Z_]{3,}" | sort -u > /tmp/referenced_vars.txt

# Schritt 3: Definiert aber nie referenziert (Leiche)
comm -23 /tmp/defined_vars.txt /tmp/referenced_vars.txt

# Schritt 4: Referenziert aber nie definiert (fehlende Config)
comm -13 /tmp/defined_vars.txt /tmp/referenced_vars.txt

# Schritt 5: ENABLE_/FEATURE_/FLAG_ Vars die auf false/0/leer stehen
grep -E "^(ENABLE_|FEATURE_|FLAG_|USE_)" .env .env.example 2>/dev/null | grep -E "=(false|0|)$"
```

**Interpretations-Matrix:**

| Befund | Bedeutung | Aktion |
|--------|-----------|--------|
| Definiert, nie referenziert | Env-Var-Leiche, frueheres Feature entfernt | Aus .env/.env.example entfernen |
| Referenziert, nie definiert | Fehlende Config (Laufzeitfehler moeglich) | In .env.example dokumentieren |
| ENABLE_X=false seit >3 Monaten | Feature nie aktiviert | Code hinter dem Flag + Flag entfernen |
| NEXT_PUBLIC_* nie in Frontend importiert | Build-Variable ohne Consumer | Entfernen |

**Output im Report:**

| Env-Var | Status | Definiert in | Referenziert von | Empfehlung |
|---------|--------|-------------|-----------------|------------|
| ENABLE_ANALYTICS | Leiche | .env.example | 0 Dateien | Entfernen |
| SENTRY_DSN | Leiche | .env.example | 0 Dateien (Sentry entfernt) | Entfernen |
| DATABASE_URL | OK | .env | 3 Dateien | Behalten |
| FEATURE_EVENTS | Leiche (false) | .env | 0 Dateien (Page entfernt) | Entfernen |

---

## 8. Documentation Architecture Audit (Motion/Inventory Waste)

**Anti-Pattern:** Dokumentationsstruktur folgt keiner erkennbaren Logik:
- `.claude/` hat zu viele Unterordner (>15 ist "Ordner-Chaos")
- Duplikat-Ordner wie `handoffs/` UND `handovers/`
- Projekte haben inkonsistente Struktur (manche ohne INDEX.md/ROADMAP.md)
- CLAUDE.md hat veraltete/fehlende Index-Eintraege
- **CLAUDE.md zu gross (>200 Zeilen)**: Verletzt Progressive Disclosure Prinzip

**Erwartung:** Progressive Disclosure-Konformitaet:
- `.claude/` hat klare, dokumentierte Ordner-Struktur (<15 Ordner)
- Alle Ordner sind in CLAUDE.md unter "Where to Look" referenziert
- Alle aktiven Projekte haben INDEX.md + Planungs-Dokument (ROADMAP.md oder .plan/)
- Keine Projekt-Duplikate (alte Versionen in `.archive/` oder geloescht)
- **CLAUDE.md bleibt unter 200 Zeilen** (kritische Grenze fuer Auto-Load)

**Analyse-Befehle (read-only):**
```bash
# .claude/ Ordner-Struktur analysieren
ls -d .claude/*/ | wc -l  # Anzahl Unterordner
ls -d .claude/*/ | sort   # Alle Ordner auflisten

# Duplikat-Ordner finden (ähnliche Namen)
ls -d .claude/*/ | sed 's|.claude/||' | sed 's|/||' | sort | uniq -d

# CLAUDE.md Zeilenzahl pruefen (CRITICAL: <200 Zeilen)
wc -l .claude/CLAUDE.md  # MUSS unter 200 sein

# CLAUDE.md Index-Vollstaendigkeit pruefen
grep "| .* | .* |" .claude/CLAUDE.md | grep -c "\.claude/"  # Anzahl .claude/ Referenzen in CLAUDE.md
ls -d .claude/*/ | wc -l  # Soll gleich oder groesser sein
```

**Output im Report:**

1. **.claude/ Folder Chaos Detection:**
   | Ordner | Zweck erkennbar? | In CLAUDE.md? | Empfehlung |
   |--------|------------------|---------------|------------|

2. **CLAUDE.md Size Check (CRITICAL):**
   - **Aktuelle Zeilen:** [X] / 200 (Max)
   - **Status:** PASS (<200) | WARN (180-200) | FAIL (>200)
   - **Empfehlung bei FAIL:** Use `document-sharding` skill to split CLAUDE.md

**Root Cause Analysis (DMAIC):**
- **Warum existieren Duplikate?** Historisches Wachstum ohne Refactoring
- **Warum fehlen INDEX.md?** Keine Enforcement-Rule beim Projekt-Anlegen
- **Warum .claude/ Chaos?** Keine klare Namenskonvention, fehlende Dokumentation
- **Warum CLAUDE.md zu gross?** Inkrementelles Wachstum ohne Sharding-Strategie

**Improvement Recommendations:**
1. Konsolidiere `handoffs/` + `handovers/` → Welches Format ist besser?
2. Loesche oder archive leere/veraltete Eintraege
3. Fuege Pre-Commit Hook hinzu: Prueft dass neue Projekte INDEX.md haben
4. Aktualisiere CLAUDE.md "Where to Look" mit allen .claude/ Unterordnern
5. **IF CLAUDE.md >200 Zeilen**: Run `document-sharding` skill
