# Audit Dimensions — Detail Reference

## 1. Single Responsibility

**Frage:** Hat jedes Modul/jede Klasse genau EINE Verantwortung?

**Pruefpunkte:**
- Dateien mit >500 LOC (WARNING) oder >1000 LOC (CRITICAL)
- Funktionen mit >50 LOC
- Dateien mit >3 Klassen oder >10 Top-Level Funktionen
- Dateien die mehrere Concerns mischen (z.B. DB + HTTP + Business Logic)

**Red Flags:**
```python
# crew.py — 1500 LOC, mischt alles
def create_agents(): ...        # Agent-Erstellung
def run_storyteller_stage(): ... # Orchestrierung
def generate_application(): ... # Pipeline + DB-Writes + Timing + Error Handling
class Settings: ...             # Config
```

```typescript
// BlitzService.ts — API calls + state management + UI logic
export async function generateApplication() { ... }
export function useApplicationStatus() { ... }
export function formatApplicationForUI() { ... }
```

**Green Pattern:**
```python
# Getrennte Verantwortlichkeiten
agents/storyteller.py     # Agent-Definition
pipeline/orchestrator.py  # Pipeline-Steuerung
persistence/repository.py # DB-Writes
config/settings.py        # Konfiguration
```

**Ousterhout-Prinzip: "Deep Modules" / Shallow Wrapper Detection**

Module sollen **einfache Interfaces mit komplexer Implementierung** haben (= deep).
Pass-Through-Funktionen die nur delegieren ohne Logik hinzuzufuegen sind "shallow wrappers" — sie erhoehen die API-Oberflaeche ohne Mehrwert.

```python
# RED: Shallow Wrapper — delegiert nur, fuegt nichts hinzu
def get_user(id: int) -> User:
    return user_repository.get_user(id)  # 1:1 Durchreichung

def save_settings(settings: Settings) -> None:
    return settings_service.save(settings)  # Gleiche Abstraktionsebene

# RED: Pass-Through Layer — jede Methode delegiert nur
class UserService:
    def __init__(self, repo: UserRepository):
        self.repo = repo
    def get(self, id): return self.repo.get(id)       # Pass-through
    def save(self, user): return self.repo.save(user)  # Pass-through
    def delete(self, id): return self.repo.delete(id)  # Pass-through

# GREEN: Deep Module — einfaches Interface, komplexe Implementierung
class UserService:
    def register(self, email: str, name: str) -> User:
        # Validierung + Duplikat-Check + Hashing + DB-Write + Event
        self._validate_email(email)
        if self.repo.exists_by_email(email):
            raise DuplicateUserError(email)
        user = User(email=email, name=name, password_hash=self._hash(...))
        self.repo.save(user)
        self.events.publish(UserRegistered(user))
        return user
```

```typescript
// RED: Thin wrapper hook — kein Mehrwert ueber fetch hinaus
function useUser(id: string) {
  return useQuery(['user', id], () => fetch(`/api/users/${id}`).then(r => r.json()))
}

// GREEN: Deep hook — Error Handling, Caching, Transform
function useUser(id: string) {
  return useQuery(['user', id], () => userApi.get(id), {
    staleTime: 5 * 60 * 1000,
    select: (data) => transformUserForUI(data),
    retry: 2,
  })
}
```

**Output im Report:**

| Datei | LOC | Funktionen | Klassen | Concerns | Severity |
|-------|-----|------------|---------|----------|----------|
| crew.py | 1534 | 22 | 1 | Pipeline, DB, Config, Timing | CRITICAL |
| config.py | 149 | 1 | 1 | Config only | OK |

---

## 2. Dependency Direction

> **Lesson (jobhunt 2026-03-02):** `structured_scouts.py` imported `Anthropic` directly instead of using `llm_factory`. Classic Dependency Inversion violation — high-level module depended on low-level implementation.

**Frage:** Fliessen Abhaengigkeiten nach innen (zu Abstraktionen) oder nach aussen (zu Implementierungen)?

**Pruefpunkte:**
- Importieren Business-Logic-Module direkt externe SDKs/Provider?
- Gibt es eine Factory/Abstraction die umgangen wird?
- Wuerden sich beim Wechsel des Providers >3 Dateien aendern?

**Red Flags:**
```python
# Business-Modul importiert direkt einen Provider
from anthropic import Anthropic       # Direkte SDK-Abhaengigkeit
from openai import OpenAI             # Direkte SDK-Abhaengigkeit
import boto3                          # AWS SDK in Business-Logik
from stripe import stripe             # Payment SDK in Business-Logik
```

```typescript
// Component importiert direkt eine DB-Library
import { createClient } from '@supabase/supabase-js'  // DB in Component
import Stripe from 'stripe'                             // Payment in Component
```

**Green Pattern:**
```python
# Business-Modul nutzt Abstraktion
from app.llm_factory import get_llm   # Factory-Abstraktion
from app.payment import charge_user   # Service-Abstraktion
from app.storage import save_file     # Storage-Abstraktion
```

**Output im Report:**

| Provider/SDK | Direkte Imports | Dateien | Ueber Factory? | Severity |
|--------------|-----------------|---------|----------------|----------|
| anthropic | 3 | scouts.py, reviewer.py, crew.py | llm_factory existiert, wird umgangen | CRITICAL |
| supabase | 1 | repository.py | Nein (kein Adapter) | WARNING |
| openai | 0 | — | Nur via llm_factory | OK |

---

## 3. Coupling & Cohesion

**Frage:** Wie stark sind Module miteinander verkoppelt? Gehoeren Dinge zusammen die zusammen sind?

**Pruefpunkte:**
- Module die >5 andere Module importieren (High Fan-Out)
- Module die von >5 anderen importiert werden (High Fan-In = evtl. God Module)
- Zirkulaere Abhaengigkeiten
- Imports die nur fuer einen einzelnen Wert existieren

**Red Flags:**
```python
# High Fan-Out: crew.py importiert alles
from app.agents.scout import create_scout_agent
from app.agents.librarian import create_librarian_agent
from app.agents.storyteller import create_storyteller_agent
from app.agents.reviewer import create_reviewer_agent
from app.agents.architect import create_architect_agent
from app.config import settings, SUPPORTED_CREWAI_MODELS, LLM_JUDGE_MODEL
from app.models import StructuredScoutResult
from app.structured_scouts import run_structured_scout, run_structured_librarian
from app.structured_reviewer import run_structured_review
from app.knowledge import get_knowledge_source
from app.prompt_loader import PromptLoader
from app.llm_factory import LLMFactory
# 12+ imports = God Module
```

**Green Pattern:**
```python
# Low Coupling: Orchestrator kennt nur Interfaces
from app.pipeline import PipelineConfig, run_pipeline
from app.config import settings
# 2 imports = fokussiert
```

**Output im Report:**

| Modul | Fan-Out | Fan-In | Zirkulaer? | Severity |
|-------|---------|--------|------------|----------|
| crew.py | 12 | 1 | Nein | CRITICAL (God Module) |
| config.py | 0 | 8 | Nein | OK (Shared Config) |
| agents/scout.py | 3 | 2 | Nein | OK |

---

## 4. Interface Contracts

**Frage:** Sind Modul-Grenzen durch explizite Typen/Contracts definiert — oder durch implizite Konventionen?

**Pruefpunkte:**
- Funktionen die `Dict[str, Any]` oder `dict` als Parameter/Return nutzen
- Funktionen ohne Type Hints an der Modul-Grenze
- Daten die als rohes JSON/String zwischen Modulen fliessen statt als typisierte Objekte

**Red Flags:**
```python
# Untypisierte Modul-Grenze
def run_storyteller_stage(task, scout_output: str, librarian_output: str) -> Tuple[str, str, Dict]:
    # scout_output ist ein JSON-String — welches Schema? Keine Garantie.
    # Return-Typ Dict — welche Keys? Keine Garantie.
    pass

# Dict-Durchreichung ohne Schema
def process(data: dict) -> dict:
    return {"result": data["input"]}  # KeyError wenn "input" fehlt
```

```typescript
// 'any' an Modul-Grenze
export function processApplication(data: any): any { ... }
```

**Green Pattern:**
```python
# Typisierte Modul-Grenze
def run_storyteller_stage(
    task: StorytellerTask,
    scout_output: ScoutResult,
    librarian_output: LibrarianResult
) -> StorytellerOutput:
    pass

# Pydantic Model statt rohem Dict
class StorytellerOutput(BaseModel):
    cover_letter: str
    timing: TimingMetrics
```

**Output im Report:**

| Datei | Untypisierte Grenzen | Dict[str,Any] | Rohe Strings | Severity |
|-------|---------------------|---------------|--------------|----------|
| crew.py | 5 Funktionen | 3x | scout_output als str | WARNING |
| config.py | 0 | 0 | 0 | OK |

---

## 5. Error Boundary Design

> **Lesson (jobhunt 2026-03-02):** `_run_agent_with_context()` returned `""` on failure — no error, no log. The Storyteller stage had NO try/except at all. Silent failures are the hardest bugs to find.

**Frage:** Werden Fehler an der richtigen Stelle behandelt — und ist die Behandlung sichtbar?

**Pruefpunkte:**
- Bare `except:` oder `except Exception:` die alles schlucken
- Catch-Bloecke die leere Strings/None/defaults zurueckgeben statt den Fehler zu propagieren
- Fehlende Error-Handling an kritischen Stellen (z.B. externe API-Calls)
- Inkonsistente Error-Handling-Strategie (manche Stellen mit try/except, manche ohne)

**Red Flags:**
```python
# Silent Catch — Fehler wird verschluckt
try:
    result = external_api_call()
except Exception:
    result = ""  # Leerer String statt Fehler — Caller merkt nichts

# Bare except — faengt ALLES (inkl. KeyboardInterrupt, SystemExit)
try:
    process()
except:
    pass

# Inkonsistent — 3 von 4 Pipeline-Steps haben try/except, einer nicht
try: scout()        # Hat Error Handling
except: fallback()
try: librarian()    # Hat Error Handling
except: fallback()
storyteller()       # KEIN Error Handling <- Bug
try: reviewer()     # Hat Error Handling
except: fallback()
```

**Green Pattern:**
```python
# Explizite Fehlerbehandlung mit Logging
try:
    result = external_api_call()
except APIError as e:
    logger.error(f"API call failed: {e}")
    raise PipelineError(f"Stage failed: {e}") from e

# Konsistente Strategie fuer alle Pipeline-Steps
for stage in [scout, librarian, storyteller, reviewer]:
    try:
        result = stage.execute()
    except StageError as e:
        logger.error(f"{stage.name} failed: {e}")
        raise
```

**Ousterhout-Prinzip: "Define Errors Out of Existence"**

APIs so designen, dass Fehler-Zustaende gar nicht entstehen koennen.
Wenn jeder Caller defensiv pruefen muss → API-Design ist falsch.

```python
# RED: Caller muss pruefen
user = get_user(id)          # → None wenn nicht gefunden
if user is None:             # Jeder Caller muss das machen
    raise NotFoundError()

# GREEN: Error defined away
user = get_or_create_user(id)  # → immer gueltig

# RED: Exception wenn nicht vorhanden
delete_file(path)            # → throws FileNotFoundError

# GREEN: Idempotent, kein Error moeglich
ensure_file_removed(path)    # → immer erfolgreich
```

**Output im Report:**

| Datei | Bare except | Silent Catch | Fehlende Behandlung | Severity |
|-------|-------------|--------------|---------------------|----------|
| crew.py:770 | — | `return ""` nach leerem Output | Storyteller ohne try/except | CRITICAL |
| crew.py:1296 | — | — | — (hat try/except) | OK |

---

## 6. Abstraction Leakage

**Frage:** Kennen hoehere Ebenen Details der tieferen Ebenen die sie nicht kennen sollten?

**Pruefpunkte:**
- Business-Logik die Framework-spezifische Typen nutzt (z.B. `HTTPException` in einem Service)
- Orchestration-Code der DB-Queries macht
- UI-Komponenten die Backend-Interna kennen (z.B. DB-Spaltennamen)
- Config-Details die in mehreren Schichten dupliziert werden

**Red Flags:**
```python
# Orchestrator kennt DB-Details
def generate_application(...):
    # Pipeline-Logik
    result = run_pipeline(...)
    # Ploetzlich DB-Write im Orchestrator
    supabase.table("applications").update({
        "cover_letter": result.cover_letter,
        "status": "draft"
    }).eq("id", application_id).execute()
```

```typescript
// Component kennt DB-Spaltennamen
const { data } = await supabase
  .from('applications')
  .select('cover_letter_text, review_score_normalized, agent_timing_json')
  // ^ DB-Schema-Details in der UI-Schicht
```

**Green Pattern:**
```python
# Orchestrator delegiert Persistence
def generate_application(...):
    result = run_pipeline(...)
    repository.save_application_result(application_id, result)
    # Orchestrator kennt keine DB-Details
```

```typescript
// Component nutzt Service-Abstraktion
const application = await applicationService.get(id)
// application.coverLetter — kein DB-Schema sichtbar
```
