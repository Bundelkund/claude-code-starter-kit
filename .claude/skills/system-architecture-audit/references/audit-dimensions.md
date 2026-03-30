# Audit-Dimensionen (Detail)

## 1. Responsibility Distribution

**Frage:** Wer ist für welche Verantwortung zuständig?

**Prüfpunkte:**
- Wo wird der initiale DB-Record erstellt? (Frontend/Backend/Edge Function)
- Wer orchestriert lange Operationen? (Frontend/Backend/Queue)
- Wer schreibt Ergebnisse in die DB? (Aufrufer/Ausführer)

**Red Flags:**
```typescript
// Frontend macht INSERT + wartet + UPDATE
const { data } = await supabase.from('applications').insert({...})
const result = await fetch('/api/generate', {...})  // 120s warten
await supabase.from('applications').update({...})   // Frontend schreibt Ergebnis
```

**Green Pattern:**
```typescript
// Fire-and-forget, Backend übernimmt alles
const { job_id } = await fetch('/api/generate', { job_id: x })
// Backend: INSERT → Process → UPDATE → Notify
// Frontend: Subscription auf Realtime-Event
```

**Grep-Patterns:**
```bash
# Frontend DB-Writes finden
grep -rn "supabase.*\.\(insert\|update\|delete\|upsert\)(" frontend/src/
grep -rn "prisma\.\w*\.\(create\|update\|delete\)" frontend/src/
```

---

## 2. Timeout & Failure Handling

**Frage:** Was passiert wenn eine Operation 60+ Sekunden dauert oder scheitert?

**Prüfpunkte:**
- Wie lange wartet das Frontend maximal?
- Was passiert bei Timeout? (Retry/Fail/Background-Continue)
- Gibt es Zombie-Records? (status='pending' für immer)
- Kann der User den Tab schließen ohne Datenverlust?
- Sind Fallback-Pfade beobachtbar? (`x or default` ohne Logging = blinder Fleck)

> **Lesson (jobhunt 2026-03-06):** `review_output.json_dict or {}` fiel lautlos auf leeres Dict zurück. Score wurde 7.0, Decision "NEEDS_REVISION" — ohne Log-Eintrag. Pipeline "funktionierte" mit falschen Ergebnissen, ohne Möglichkeit das zu erkennen.

**Red Flags:**
```typescript
// Langer synchroner Wait
const TIMEOUT = 120000  // 2 Minuten!
setTimeout(() => controller.abort(), TIMEOUT)

// User schließt Tab → Record bleibt auf 'generating'
```

**Green Pattern:**
```typescript
// Sofortige Response, Background-Processing
const { job_id, status } = await api.startGeneration(data)
// status: 'queued' - User kann Tab schließen
// Backend arbeitet weiter, sendet Push wenn fertig
```

**Grep-Patterns:**
```bash
# Lange Timeouts finden
grep -rn "TIMEOUT.*[0-9]\{5,\}" frontend/src/
grep -rn "setTimeout.*[0-9]\{5,\}" frontend/src/
grep -rn "AbortController" frontend/src/
```

---

## 3. State Management Location

**Frage:** Wo ist die Single Source of Truth für Status-Übergänge?

**Prüfpunkte:**
- Wo wird `status: 'generating' → 'draft'` gesetzt?
- Kann es Race Conditions geben? (2x klicken = 2 Records?)
- Gibt es optimistic updates die nie bestätigt werden?

**Red Flags:**
```typescript
// Status-Übergänge im Frontend
await supabase.from('applications').update({ status: 'draft' })

// Kein Idempotency-Key
const handleClick = () => createApplication()  // 2x klicken = 2 Records
```

**Green Pattern:**
```typescript
// Backend State Machine
// POST /applications → Backend setzt status='pending'
// Worker processed → Backend setzt status='completed'
// Frontend nur READ, nie WRITE auf status

// Idempotency
const handleClick = () => createApplication({ idempotency_key: jobId })
```

**Grep-Patterns:**
```bash
# Status-Writes im Frontend
grep -rn "status:.*['\"]generating['\"]" frontend/src/
grep -rn "status:.*['\"]pending['\"]" frontend/src/
grep -rn "\.update.*status" frontend/src/
```

---

## 4. API Contract Symmetry

**Frage:** Ist das API-Design symmetrisch (Request ↔ Response ↔ Notification)?

**Prüfpunkte:**
- Request: Was schickt das Frontend?
- Response: Was kommt synchron zurück?
- Notification: Wie erfährt das Frontend vom Ergebnis?

**Red Flags:**
```typescript
// Asymmetrisch: Request klein, Response riesig nach langer Wartezeit
POST /generate { job_id: 123 }
← 120s später →
{ cover_letter: "...", analysis: "...", cv: "...", metadata: {...} }
```

**Green Pattern:**
```typescript
// Symmetrisch: Request → Ack → Notification
POST /generate { job_id: 123 }
← sofort →
{ request_id: "abc", status: "queued", estimated_seconds: 45 }

// Später via WebSocket/Realtime:
{ event: "generation_complete", request_id: "abc", result_url: "/results/abc" }
```

**Grep-Patterns:**
```bash
# API-Calls finden und Response-Handling analysieren
grep -rn "await fetch.*generate" frontend/src/
grep -rn "useMutation" frontend/src/
```

---

## 5. Data Flow Direction

**Frage:** Fließen Daten in die richtige Richtung?

**Prüfpunkte:**
- Liest das Frontend nur oder schreibt es auch?
- Greift das Frontend direkt auf die DB zu?
- Gibt es Business Logic im Frontend die ins Backend gehört?

**Red Flags:**
```typescript
// Frontend schreibt direkt in DB
await supabase.from('applications').update({
  analysis: result.analysis,
  review_score: result.review.score,
  cv_generated: result.metadata.cv,
})

// Business Logic im Frontend
if (result.review.score < 7) {
  await supabase.from('applications').update({ status: 'needs_revision' })
}
```

**Green Pattern:**
```typescript
// Frontend hat nur Read-Zugriff
const { data } = await supabase.from('applications').select('*')

// Writes nur über API
await api.updateApplication(id, { notes: 'User notes' })

// Business Logic im Backend
// Backend entscheidet: score < 7 → status = 'needs_revision'
```

**Grep-Patterns:**
```bash
# Alle Supabase-Writes im Frontend
grep -rn "supabase\." frontend/src/ | grep -E "\.(insert|update|delete|upsert)\("

# Business Logic Pattern
grep -rn "if.*score.*status" frontend/src/
grep -rn "if.*result.*update" frontend/src/
```

### 5b. Data Flow Completeness (Writer/Reader Mapping)

> **Origin (wonderapply 2026-03-27):** Letter Forge wrote to `wa_profile_sections`, Ranking read from `profiles`. No sync. Result: Ranking always failed because profile data was "missing". Two tables, same purpose, no bridge.

**Frage:** Hat jede Tabelle sowohl Writer als auch Reader — und greifen sie auf dieselbe Tabelle zu?

**Prüfpunkte:**
- Für jede Supabase-Tabelle: Wer schreibt rein? Wer liest daraus?
- Gibt es Tabellen die nur gelesen aber nie geschrieben werden (externer Writer wie n8n)?
- Gibt es zwei Tabellen die denselben Zweck erfüllen ohne Sync-Mechanismus?

**Red Flags:**
```
# profiles table: READ by ranking, apply endpoints
#                  WRITE by NOBODY in this repo (!) → externer Writer? Oder Bug?

# wa_profile_sections: WRITE by forge endpoints
#                       READ by forge endpoints only → Ranking liest hier NICHT

# Zwei Tabellen für "Profil-Daten", kein Sync → Daten-Silos
```

**Green Pattern:**
```
# profiles table: WRITE by forge_service.sync_section_to_profile()
#                  READ by ranking, apply endpoints
# wa_profile_sections: WRITE by forge endpoints
#                       READ by forge endpoints + sync bridge
# → Sync existiert, Single Source of Truth klar definiert
```

**Automatisiert prüfen:**
```bash
# Scanner-Script ausführen (liegt in references/)
bash references/data-flow-scanner.sh <repo-path>

# Oder manuell mit ripgrep:
# Python: Alle Tabellenzugriffe
rg '\.(?:table|from_?)\(["'"'"'](\w+)["'"'"']\)\.(\w+)' --pcre2 -o backend/

# TypeScript: Alle Tabellenzugriffe
rg '\.from\(["'"'"'`](\w+)["'"'"'`]\)\.(\w+)' --pcre2 -o frontend/src/
```

**Artefakt:** Generiere `DATA_FLOWS.md` als Audit-Output:

```markdown
## Data Flow Map — <project>

| Table | Writers (Service/File) | Readers (Service/File) | Sync | Warning |
|-------|----------------------|----------------------|------|---------|
| profiles | forge_service.sync_section_to_profile() | rank.py, apply.py | ← wa_profile_sections | |
| wa_profile_sections | forge.py | forge.py | → profiles | |
| jobs | n8n scraper (external) | jobs.py, rank.py | | READ-ONLY in app |
| user_job_data | rank.py | jobs.py | | |
```

**Severity:**
- CRITICAL: Tabelle hat Reader aber keinen Writer, und kein dokumentierter externer Writer
- CRITICAL: Zwei Tabellen mit semantischer Überlappung ohne Sync-Mechanismus
- WARNING: Tabelle hat Writer aber keinen Reader im selben Repo
- INFO: Tabelle wird nur von externen Quellen (n8n, migrations) geschrieben

### 5c. Endpoint-Caller-Match (Frontend↔Backend Feature Sync)

> **Neu in v1.4.** Origin: JobHunt Cleanup (2026-03) — Events-Page im Frontend geloescht, aber Worker-Events-Routes blieben als tote API-Endpunkte stehen. Kein Review pruefte ob Backend-Endpoints noch Frontend-Consumer haben.

**Frage:** Hat jeder Backend-Endpoint mindestens einen Frontend-Caller — und ruft das Frontend nur Endpoints auf die existieren?

**Pruefpunkte:**
- Fuer jeden API-Endpoint (FastAPI `@app.get/post`, Express `router.get/post`, etc.): Gibt es einen `fetch`/`axios`/`supabase.rpc`/`supabase.functions.invoke` Call im Frontend?
- Fuer jeden Frontend-API-Call: Existiert der angerufene Endpoint im Backend?
- Gibt es ganze API-Router die von keinem Frontend-Code referenziert werden?

**Analyse-Befehle (read-only):**
```bash
# Schritt 1: Alle Backend-Endpoints sammeln
# FastAPI
grep -rn "@app\.\(get\|post\|put\|delete\|patch\)\|@router\.\(get\|post\|put\|delete\|patch\)" \
  --include="*.py" backend/ worker/ | grep -oP '["'"'"'](/[a-z/_{}.-]+)["'"'"']' | sort -u > /tmp/backend_endpoints.txt

# Express/Next.js
grep -rn "router\.\(get\|post\|put\|delete\)" --include="*.ts" --include="*.js" backend/ \
  | grep -oP '["'"'"'](/[a-z/_{}.-]+)["'"'"']' | sort -u >> /tmp/backend_endpoints.txt

# Schritt 2: Alle Frontend-API-Calls sammeln
grep -rn "fetch(\|axios\.\|\.rpc(\|\.functions\.invoke(\|api\.\|/api/" \
  --include="*.ts" --include="*.tsx" frontend/src/ | grep -oP '["'"'"'`](/[a-z/_{}.-]+)["'"'"'`]' \
  | sort -u > /tmp/frontend_calls.txt

# Schritt 3: Backend-Endpoints ohne Frontend-Caller
while read endpoint; do
  # Normalisiere (entferne Path-Parameter)
  pattern=$(echo "$endpoint" | sed 's/{[^}]*}/[^/]*/g')
  count=$(grep -c "$pattern" /tmp/frontend_calls.txt 2>/dev/null || echo 0)
  [ "$count" -eq 0 ] && echo "ORPHAN ENDPOINT: $endpoint"
done < /tmp/backend_endpoints.txt

# Schritt 4: Gemountete Router ohne Frontend-Referenz
grep -rn "include_router\|app\.mount\|app\.use" --include="*.py" --include="*.ts" backend/ worker/
# Fuer jeden Router: Wird der Prefix-Pfad im Frontend referenziert?
```

**Interpretations-Matrix:**

| Befund | Bedeutung | Aktion |
|--------|-----------|--------|
| Backend-Endpoint ohne Frontend-Caller | Toter Endpoint ODER externer Caller (n8n, Cron) | Pruefen: Wird er von n8n/Cron/externem Service aufgerufen? Wenn nein: entfernen |
| Frontend-Call ohne Backend-Endpoint | Broken Call (404 in Production) | CRITICAL — sofort fixen |
| Ganzer Router ohne Frontend-Referenz | Feature-Modul komplett ungenutzt | Entfernen (mit zugehoerigen Models/Services) |
| Endpoint nur von Tests aufgerufen | Test-only API | WARNING — Tests testen toten Code |

**Output im Report:**

| Endpoint | Backend-Datei | Frontend-Caller | Status |
|----------|-------------|-----------------|--------|
| GET /events | worker/routes/events.py | 0 (Page entfernt) | ORPHAN — entfernen |
| POST /crew/generate | backend/api/crew.py | useBlitzBewerbung.ts | OK |
| GET /health | backend/api/health.py | 0 | OK (Health-Check, externer Caller) |

**Severity:**
- CRITICAL: Frontend ruft Endpoint auf der nicht existiert (404-Risiko)
- WARNING: Backend-Endpoint ohne Frontend-Caller und ohne dokumentierten externen Caller
- INFO: Health/Metrics-Endpoints ohne Frontend-Caller (erwartetes Pattern)

---

## 6. Validation Boundaries

**Frage:** Wo wird validiert - und ist das sicher?

**Prüfpunkte:**
- Frontend-Validierung: UX (sofortiges Feedback)
- Backend-Validierung: Security (nie trusten)
- Kann man die API ohne Frontend-Validierung aufrufen?

**Red Flags:**
```tsx
// Nur Frontend-Validierung
{!profile && (
  <p className="text-destructive">Bitte Profil ausfüllen</p>
)}
// Button ist disabled, aber API prüft nicht!

// API akzeptiert alles
@app.post("/generate")
async def generate(request: GenerateRequest):
    # Keine Prüfung ob profile_data vollständig
    return generate_application(request)
```

**Green Pattern:**
```tsx
// Frontend: UX-Feedback
{!profile && <Warning>Profil unvollständig</Warning>}

// Backend: Security-Validierung
@app.post("/generate")
async def generate(request: GenerateRequest):
    if not request.profile_data.cv_text:
        raise HTTPException(422, "CV required")
    if not request.profile_data.target_roles:
        raise HTTPException(422, "Target roles required")
```

**Grep-Patterns:**
```bash
# Frontend-only Validierung finden
grep -rn "disabled.*!profile" frontend/src/
grep -rn "if.*!profile.*return" frontend/src/

# Backend-Validierung prüfen
grep -rn "HTTPException.*422" backend/
grep -rn "raise.*Validation" backend/
```

---

## 7. Configuration vs. Code

**Frage:** Sind Konfigurationsentscheidungen hardcoded?

**Prüfpunkte:**
- Wo wird das LLM-Model ausgewählt?
- Kann man A/B-Tests ohne Code-Deployment machen?
- Sind Timeouts/Limits konfigurierbar?

**Red Flags:**
```python
# Hardcoded im Code
LLM_MODEL = "claude-3-haiku"
MAX_ITERATIONS = 5
TIMEOUT_SECONDS = 120

# Änderung erfordert Deployment
```

**Green Pattern:**
```python
# Config-Datei oder Environment
LLM_MODEL = os.getenv("LLM_MODEL", "claude-3-haiku")
MAX_ITERATIONS = config.get("max_iterations", 5)

# Oder DB-basiert für Runtime-Änderungen
settings = await db.get_settings(user_id)
model = settings.preferred_model or DEFAULT_MODEL
```

**Grep-Patterns:**
```bash
# Hardcoded Configs finden
grep -rn "MODEL.*=.*['\"]claude" backend/
grep -rn "MODEL.*=.*['\"]gpt" backend/
grep -rn "TIMEOUT.*=.*[0-9]" backend/ frontend/
grep -rn "MAX_.*=.*[0-9]" backend/
```

---

## 7a. Config Source Consistency

> **Lesson (jobhunt 2026-03-02):** `llm_config.yaml` sagte OpenAI, `config.py` sagte Anthropic. Structured Modules ignorierten die neue Config komplett. Kein Review fand den Widerspruch.

**Frage:** Wird dieselbe Entscheidung an mehreren Stellen definiert — und stimmen die Werte ueberein?

**Pruefpunkte:**
- Gibt es mehrere Quellen fuer dieselbe Konfiguration? (config.py + config.yaml + .env + hardcoded)
- Wenn ja: Welche Quelle "gewinnt" zur Laufzeit?
- Gibt es Code-Pfade die eine Quelle ignorieren und direkt eine andere nutzen?

**Red Flags:**
```python
# config.yaml sagt OpenAI
defaults:
  model: openai/gpt-4o-mini

# config.py sagt Anthropic (Widerspruch!)
LLM_MODEL: str = os.getenv("LLM_MODEL", "claude-3-5-haiku-20241022")

# Modul nutzt config.py direkt, ignoriert config.yaml
client = Anthropic(api_key=settings.ANTHROPIC_API_KEY)
response = client.messages.create(model=settings.LLM_MODEL, ...)
```

**Green Pattern:**
```python
# Eine Quelle, alle nutzen sie
model = config_factory.get_model("scout")  # Liest aus config.yaml
# Kein Modul instanziiert direkt einen Provider-Client
```

**Grep-Patterns:**
```bash
# Alle Stellen finden die Model-IDs definieren
grep -rn "MODEL.*=\|model.*=\|model:" --include="*.py" --include="*.yaml" --include="*.yml" --include="*.env" backend/

# Pruefen ob Provider-Clients direkt instanziiert werden (statt ueber Factory)
grep -rn "Anthropic()\|OpenAI()\|Gemini()" --include="*.py" backend/

# Config-Dateien mit gleicher Semantik finden
find backend/ -name "*.yaml" -o -name "*.yml" -o -name "config*.py" -o -name "settings*.py"
```

**Output im Report:**

| Config-Entscheidung | Quellen | Werte | Konsistent? |
|---------------------|---------|-------|-------------|
| LLM Model | config.yaml, config.py, .env | gpt-4o-mini, claude-3-5-haiku, (leer) | Nein |
| DB URL | config.py, .env | (gleich) | Ja |

---

## 7b. External Reference Validity

> **Lesson (jobhunt 2026-03-02):** `claude-3-5-haiku-20241022` war retired — 404 in Production. Kein Review prueft ob referenzierte externe Ressourcen noch existieren.

**Frage:** Sind referenzierte externe Ressourcen (Model-IDs, Packages, APIs, Base Images) noch gueltig?

**Kategorien:**

| Kategorie | Beispiele | Risiko |
|-----------|-----------|--------|
| **LLM Model-IDs** | `claude-3-5-haiku-20241022`, `gpt-4-0613` | Provider retired das Modell → 404 |
| **API-Versionen** | `/api/v1/`, SDK `anthropic>=0.18` | Deprecated Version → Breaking Changes |
| **Package-Namen** | `python-dotenv`, `crewai` | Renamed/abandoned → Install-Fehler |
| **Service-URLs** | `https://api.anthropic.com/v1` | Endpoint verschoben/entfernt |
| **Docker Base Images** | `python:3.11-slim`, `node:18-alpine` | EOL Version → Security-Risiko |
| **Feature Flags** | `ENABLE_LEGACY_SCOUT=true` | Flag referenziert Code der nicht mehr existiert |

**Pruefpunkte:**
- Sammle alle externen Referenzen im Projekt
- Kategorisiere nach Typ (Model, Package, URL, Image)
- Pruefe auf bekannte Deprecations (z.B. Model-IDs mit Datumsuffix aelter als 12 Monate)

**Red Flags:**
```python
# Model-ID mit Datum > 12 Monate alt
model = "claude-3-5-haiku-20241022"  # Oktober 2024 — pruefe ob noch aktiv

# Pinned SDK-Version die bekannte Issues hat
anthropic>=0.18,<0.20  # Ist 0.18 noch supported?

# Docker Base Image mit EOL-Version
FROM python:3.8-slim  # Python 3.8 ist EOL seit Oktober 2024
```

**Green Pattern:**
```python
# Model-ID ohne Datumssuffix (Provider routet auf aktuellste Version)
model = "claude-sonnet-4-5"  # Kein Datumssuffix = immer aktuell

# Flexible SDK-Version
anthropic>=0.40  # Nur Minimum, kein oberes Limit

# Aktuelle Base Image
FROM python:3.12-slim  # Aktuell supported
```

**Grep-Patterns:**
```bash
# Model-IDs mit Datumssuffix finden (potenziell veraltet)
grep -rn "['\"]claude-.*-[0-9]\{8\}['\"]" --include="*.py" --include="*.yaml" backend/
grep -rn "['\"]gpt-.*-[0-9]\{4\}['\"]" --include="*.py" --include="*.yaml" backend/

# Docker Base Images pruefen
grep -rn "^FROM " --include="Dockerfile*" .

# Pinned Package-Versionen in requirements
grep -rn "==\|<=" requirements*.txt pyproject.toml 2>/dev/null

# Hardcoded externe URLs
grep -rn "https://api\.\|https://.*\.com/v[0-9]" --include="*.py" backend/
```

**Output im Report:**

| Referenz | Typ | Wert | Alter | Risiko |
|----------|-----|------|-------|--------|
| config.py:123 | Model-ID | claude-3-5-haiku-20241022 | 17 Monate | Retired |
| Dockerfile:1 | Base Image | python:3.11-slim | OK | Supported bis 2027 |
| requirements.txt:5 | Package | anthropic==0.40.0 | OK | Aktuell |

---

## 7c. Migration Completeness

> **Lesson (jobhunt 2026-03-02):** `llm_factory.py` wurde eingefuehrt, aber `structured_scouts.py` und `structured_reviewer.py` nutzten weiterhin direkte `Anthropic()` Calls. Die Migration war unvollstaendig.

**Frage:** Wenn ein neues System (Config, SDK, Pattern) eingefuehrt wurde — nutzen ALLE Code-Pfade es auch?

**Pruefpunkte:**
- Identifiziere das "neue" System (Factory, Wrapper, Config-Datei)
- Suche nach Code der das neue System umgeht (direkte Imports, alte Clients, Legacy-Fallbacks)
- Pruefe ob Fallback-Ketten zurueck zum alten System fuehren

**Red Flags:**
```python
# Neues System: llm_factory.get_llm()
# Altes System: Direkte Anthropic() Instanziierung

# Modul A nutzt Factory (korrekt)
llm = LLMFactory.get_llm("storyteller")

# Modul B umgeht Factory (Zombie)
from anthropic import Anthropic
client = Anthropic(api_key=settings.ANTHROPIC_API_KEY)

# Fallback-Kette fuehrt zurueck zum alten System
try:
    result = new_structured_call()  # Neues System
except:
    result = legacy_crew.kickoff()  # Altes System als Fallback!
```

**Green Pattern:**
```python
# Ein System, keine Ausnahmen
llm = LLMFactory.get_llm(agent_name)  # Einziger Weg ein LLM zu bekommen

# Kein Import des alten Systems
# from anthropic import Anthropic  ← geloescht
# Kein Fallback auf altes System
# except: legacy_crew.kickoff()  ← geloescht
```

**Grep-Patterns:**
```bash
# Neues System finden (Factory/Wrapper)
grep -rn "factory\|Factory\|get_llm\|create_llm" --include="*.py" backend/

# Altes System finden (direkte Provider-Imports die Factory umgehen)
grep -rn "from anthropic import\|from openai import\|import anthropic\|import openai" --include="*.py" backend/
# Ausschliessen: die Factory selbst und Tests
# | grep -v "llm_factory\|test_\|conftest"

# Fallback-Ketten finden (try/except die auf Legacy zurueckfallen)
grep -rn "falling back to legacy\|fallback.*legacy\|legacy.*fallback" --include="*.py" backend/

# Direkte Client-Instanziierung ausserhalb der Factory
grep -rn "Anthropic(\|OpenAI(\|Gemini(" --include="*.py" backend/ | grep -v "factory\|test"
```

**Output im Report:**

| Neues System | Alte Referenzen | Dateien | Status |
|--------------|-----------------|---------|--------|
| llm_factory.get_llm() | `Anthropic()` direkt | structured_scouts.py, structured_reviewer.py | Unvollstaendig |
| llm_config.yaml | `settings.LLM_MODEL` Defaults | config.py:123, config.py:133 | Unvollstaendig |
| Structured Outputs | Legacy CrewAI Fallbacks | crew.py:1299, 1341, 1385 | Fallback aktiv |

**Migration-Vollstaendigkeits-Score:**
```
Neue System-Aufrufe: 8
Alte System-Aufrufe (aktiv): 5
Alte System-Aufrufe (Fallback): 3
Score: 8 / (8 + 5 + 3) = 50% migriert
```

---

## 8. Instrumentation & Tooling Boundaries

> **Kern-Frage:** Sind externe Tools (Langfuse, DeepEval, Sentry, etc.) sauber von der Business Logic getrennt — oder crasht die App wenn man sie entfernt?

**Prüfpunkte:**
- Sind Observability-Calls (Langfuse, Sentry, DataDog) inline in Business-Funktionen oder als Decorator/Middleware?
- Sind Eval-Frameworks (DeepEval, RAGAS) in Production-Code oder nur in Test/CI?
- Kann man das Tool entfernen/deaktivieren ohne Business Logic zu ändern?
- Werden Tool-Ergebnisse für Geschäftsentscheidungen genutzt? (z.B. DeepEval-Score steuert Retry-Logik = Kopplung)
- Werden mehrere Versionen desselben Outputs erzeugt? (z.B. einmal für die App, einmal für Langfuse = Duplication)

**Kategorien externer Tools:**

| Kategorie | Beispiele | Gehört NICHT in Business Logic |
|-----------|-----------|-------------------------------|
| **LLM Observability** | Langfuse, LangSmith, Helicone | Traces, Spans, Cost Tracking |
| **LLM Evaluation** | DeepEval, RAGAS, promptfoo | Assertions, Benchmarks, Scoring |
| **Error Tracking** | Sentry, Bugsnag, Rollbar | Error capture, breadcrumbs |
| **APM** | DataDog, New Relic, Grafana | Metrics, traces, dashboards |
| **Logging** | Structured Logging libs | OK inline, aber nicht Tool-spezifisch |

**Red Flags:**
```python
# Langfuse INLINE in Business Logic — Kopplung!
from langfuse import Langfuse

def generate_cover_letter(job_data, profile):
    langfuse = Langfuse()
    trace = langfuse.trace(name="cover-letter-gen")  # Instrumentierung IN der Funktion

    prompt = build_prompt(job_data, profile)
    span = trace.span(name="llm-call")  # Mehr Instrumentierung
    result = llm.generate(prompt)
    span.end()

    # DeepEval IN Production Code — gehört in Tests!
    from deepeval.metrics import AnswerRelevancyMetric
    metric = AnswerRelevancyMetric()
    score = metric.measure(result, job_data)  # Eval blockiert Production

    if score < 0.7:  # Business-Entscheidung basiert auf Eval-Tool!
        result = llm.generate(prompt, temperature=0.3)  # Retry wegen Tool-Score

    trace.update(output=result)  # Nochmal Instrumentierung
    return result

# Output wird doppelt gebaut — einmal für App, einmal für Tool
response_for_app = format_response(result)
response_for_langfuse = format_for_langfuse(result)  # Duplication!
```

**Green Pattern:**
```python
# Business Logic REIN — keine Tool-Imports
def generate_cover_letter(job_data, profile):
    prompt = build_prompt(job_data, profile)
    result = llm.generate(prompt)
    return result

# Instrumentierung als Decorator/Middleware (separate Schicht)
@observe(name="cover-letter-gen")  # Langfuse Decorator — entfernbar ohne Code-Änderung
def generate_cover_letter(job_data, profile):
    ...

# Oder: Callback-basiert (LLM Client konfiguriert einmal global)
# config.py
llm_client = ChatAnthropic(
    callbacks=[LangfuseCallbackHandler()]  # Eine Stelle, nicht in jeder Funktion
)

# Eval NUR in Tests/CI, nie in Production
# tests/test_quality.py
def test_cover_letter_relevancy():
    result = generate_cover_letter(mock_job, mock_profile)
    metric = AnswerRelevancyMetric()
    assert metric.measure(result, mock_job) > 0.7
```

**Grep-Patterns:**
```bash
# Langfuse inline in Business-Code (nicht in config/middleware)
grep -rn "from langfuse\|import langfuse\|Langfuse()" --include="*.py" backend/ \
  | grep -v "config\|middleware\|callback\|test\|conftest"

# DeepEval in Production-Code (sollte nur in tests/ sein)
grep -rn "from deepeval\|import deepeval\|DeepEval" --include="*.py" backend/ \
  | grep -v "test\|eval\|benchmark\|ci"

# Sentry inline statt middleware
grep -rn "sentry_sdk.capture\|capture_exception\|capture_message" --include="*.py" backend/ \
  | grep -v "middleware\|handler\|config"

# Tool-spezifische Formate (Output-Duplication)
grep -rn "format_for_langfuse\|format_for_sentry\|to_langfuse\|to_deepeval" --include="*.py" backend/

# Tool-Scores die Business-Entscheidungen steuern
grep -rn "\.measure\|\.evaluate\|\.score" --include="*.py" backend/ \
  | grep -v "test\|eval\|benchmark"
```

**Severity-Regeln:**
- Eval-Framework (DeepEval/RAGAS) in Production-Code = CRITICAL (blockiert Pipeline, externe Abhängigkeit im Hot Path)
- Observability inline in >5 Business-Funktionen = WARNING (Refactor zu Decorator/Middleware)
- Tool-Score steuert Business-Entscheidung = CRITICAL (Geschäftslogik hängt von externem Tool ab)
- Output-Duplication für Tools = WARNING (DRY-Verletzung, Wartungsaufwand)
- Globale Callback-Konfiguration = PASS (richtige Entkopplung)

**Output im Report:**

| Tool | Import-Stellen | Inline in Business? | Entfernbar ohne Code-Änderung? | Severity |
|------|---------------|---------------------|-------------------------------|----------|
| Langfuse | 12 Dateien | 8 inline, 4 config | Nein (8 Funktionen ändern) | WARNING |
| DeepEval | 3 Dateien | 2 in Production | Nein (blockiert Pipeline) | CRITICAL |
| Sentry | 1 Datei | 0 (Middleware) | Ja | PASS |

---

## 9. Route-Navigation-Consistency (Frontend)

> **Neu in v1.4.** Origin: JobHunt Cleanup (2026-03) — Events-Page existierte als `<Route>` aber war aus der Navigation entfernt. Dashboard-Route existierte ohne Link. Kein Review pruefte ob definierte Routes auch erreichbar sind.

**Frage:** Ist jede definierte Route von mindestens einer Navigation/Link erreichbar — und zeigt jeder Link auf eine existierende Route?

**Pruefpunkte:**
- Fuer jede `<Route path="...">`: Gibt es mindestens einen `<Link to="...">`, `<NavLink to="...">`, oder `navigate("...")` der darauf zeigt?
- Fuer jeden `<Link to="...">` und `navigate("...")`: Existiert eine passende `<Route>`?
- Gibt es Routes die nur per Direkteingabe der URL erreichbar sind (kein UI-Pfad dorthin)?

**Analyse-Befehle (read-only):**
```bash
# Schritt 1: Alle definierten Routes sammeln
grep -rn '<Route.*path=' --include="*.tsx" --include="*.ts" frontend/src/ \
  | grep -oP 'path=["'"'"']([^"'"'"']+)["'"'"']' \
  | sed 's/path=["'"'"']//;s/["'"'"']//' | sort -u > /tmp/defined_routes.txt

# Schritt 2: Alle Link-Ziele sammeln
grep -rn '<Link.*to=\|<NavLink.*to=\|navigate(' --include="*.tsx" --include="*.ts" frontend/src/ \
  | grep -oP '(to|navigate\()=?["'"'"'`]([^"'"'"'`]+)["'"'"'`]' \
  | grep -oP '/[a-z/-]+' | sort -u > /tmp/link_targets.txt

# Schritt 3: Routes ohne Navigation (Geister-Pages)
comm -23 /tmp/defined_routes.txt /tmp/link_targets.txt

# Schritt 4: Links auf nicht-existierende Routes (Broken Links)
comm -13 /tmp/defined_routes.txt /tmp/link_targets.txt
```

**Interpretations-Matrix:**

| Befund | Bedeutung | Aktion |
|--------|-----------|--------|
| Route ohne Link/Navigation | Geister-Page — nur per URL erreichbar | Pruefen: Gewollt (z.B. OAuth Callback)? Wenn nein: Route + Page entfernen |
| Link auf nicht-existierende Route | Broken Link — User sieht 404 oder NotFound | CRITICAL — sofort fixen |
| Route nur in Test/Storybook referenziert | Test-only Page | WARNING — Route entfernen wenn Feature entfernt |
| Catch-all `*` Route | NotFound-Handler | INFO — erwartetes Pattern |

**Output im Report:**

| Route | Page-Komponente | Erreichbar via | Status |
|-------|----------------|---------------|--------|
| /jobs | Jobs.tsx | Header, MobileNav | OK |
| /events | Events.tsx | 0 Links (Navigation entfernt) | ORPHAN — entfernen |
| /dashboard | Dashboard.tsx | 0 Links | ORPHAN — entfernen |
| /profil | Profil.tsx | Header, MobileNav | OK |
| * | NotFound.tsx | Catch-all | OK |

**Severity:**
- CRITICAL: Link zeigt auf nicht-existierende Route (User sieht 404)
- WARNING: Route existiert ohne Navigation (Geister-Page, potentiell toter Code)
- INFO: Catch-all oder OAuth-Callback Routes ohne direkte Navigation
