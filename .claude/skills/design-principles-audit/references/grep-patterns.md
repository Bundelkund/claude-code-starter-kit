# Grep Patterns — Per Dimension

## Dimension 1: Single Responsibility

```bash
# Python: Grosse Dateien finden
find backend/ -name "*.py" -exec wc -l {} + | sort -rn | head -20

# TypeScript: Grosse Dateien finden
find frontend/src/ -name "*.ts" -o -name "*.tsx" | xargs wc -l 2>/dev/null | sort -rn | head -20

# Funktionen pro Datei zaehlen (Python)
for f in $(find backend/ -name "*.py"); do
  count=$(grep -c "^def \|^async def " "$f" 2>/dev/null)
  [ "$count" -gt 10 ] && echo "$count functions: $f"
done

# Klassen pro Datei zaehlen (Python)
for f in $(find backend/ -name "*.py"); do
  count=$(grep -c "^class " "$f" 2>/dev/null)
  [ "$count" -gt 3 ] && echo "$count classes: $f"
done

# Python: Shallow Wrapper Detection (Funktion mit nur 1 return-Statement das delegiert)
for f in $(find backend/ -name "*.py" -not -path "*/test*"); do
  grep -n "^def \|^async def " "$f" 2>/dev/null | while read line; do
    lineno=$(echo "$line" | cut -d: -f1)
    next=$((lineno + 1))
    body=$(sed -n "${next}p" "$f" 2>/dev/null)
    echo "$body" | grep -q "^\s*return " && echo "SHALLOW? $f:$lineno — $line"
  done
done

# TypeScript: Thin wrapper functions (single return delegation)
grep -rn "^export function\|^export async function\|^export const .* = " \
  --include="*.ts" --include="*.tsx" frontend/src/ -A2 | \
  grep -B1 "return .*\.\|return fetch\|return use" | grep "export"
```

## Dimension 2: Dependency Direction

```bash
# Python: Direkte Provider-SDK-Imports ausserhalb von Factories
grep -rn "from anthropic import\|from openai import\|import boto3\|from stripe import" \
  --include="*.py" backend/ | grep -v "factory\|adapter\|provider\|test\|conftest"

# TypeScript: Direkte DB/Service-Imports in Components
grep -rn "from '@supabase\|from 'stripe'\|from 'aws-sdk'" \
  --include="*.ts" --include="*.tsx" frontend/src/ | grep -v "lib/\|utils/\|services/"

# Provider-Wechsel-Impact: Wie viele Dateien importieren einen Provider direkt?
grep -rl "from anthropic import\|import anthropic" --include="*.py" backend/ | wc -l
# >3 = CRITICAL (Provider-Wechsel ist teuer)
# 1-3 = WARNING
# 0-1 = OK (nur Factory/Adapter)
```

## Dimension 3: Coupling & Cohesion

```bash
# Python: Fan-Out pro Datei (Anzahl lokale Imports)
for f in $(find backend/app/ -name "*.py" -not -path "*/test*"); do
  count=$(grep -c "^from app\.\|^import app\." "$f" 2>/dev/null)
  [ "$count" -gt 5 ] && echo "$count imports: $f"
done

# TypeScript: Fan-Out pro Datei
for f in $(find frontend/src/ -name "*.ts" -o -name "*.tsx" | grep -v test); do
  count=$(grep -c "^import.*from '\.\./\|^import.*from '@/" "$f" 2>/dev/null)
  [ "$count" -gt 7 ] && echo "$count imports: $f"
done

# Zirkulaere Imports finden (Python — einfache Heuristik)
# Datei A importiert B UND B importiert A
for f in $(find backend/app/ -name "*.py"); do
  module=$(basename "$f" .py)
  grep -l "from app\.$module import\|import app\.$module" backend/app/*.py 2>/dev/null | \
    while read dep; do
      dep_module=$(basename "$dep" .py)
      grep -q "from app\.$dep_module import\|import app\.$dep_module" "$f" && \
        echo "CIRCULAR: $module <-> $dep_module"
    done
done
```

## Dimension 4: Interface Contracts

```bash
# Python: Dict[str, Any] an Funktionsgrenzen
grep -rn "Dict\[str, Any\]\|-> dict\|: dict[^(]" --include="*.py" backend/app/

# Python: Funktionen ohne Return-Type-Hint
grep -rn "^def \|^async def " --include="*.py" backend/app/ | grep -v " -> "

# TypeScript: 'any' Nutzung
grep -rn ": any\|as any\|<any>" --include="*.ts" --include="*.tsx" frontend/src/

# Rohe String-Uebergabe zwischen Modulen (JSON als String statt Objekt)
grep -rn "json\.loads\|json\.dumps\|JSON\.parse\|JSON\.stringify" --include="*.py" --include="*.ts" backend/ frontend/src/
```

## Dimension 5: Error Boundary Design

```bash
# Python: Bare except (CRITICAL)
grep -rn "except:" --include="*.py" backend/ | grep -v "except:\s*#"

# Python: Silent catches (return empty/None/default after except)
grep -rn -A2 "except.*:" --include="*.py" backend/ | grep -E "return \"\"|return None|return \[\]|return \{\}|pass$"

# Python: except Exception (WARNING — zu breit)
grep -rn "except Exception" --include="*.py" backend/

# TypeScript: Empty catch blocks
grep -rn "catch.*{" --include="*.ts" --include="*.tsx" frontend/src/ -A1 | grep -E "^\s*\}|console\.log"

# Fehlende Error-Handling: API/External Calls ohne try/except
grep -rn "client\.\|api\.\|fetch(" --include="*.py" backend/ | grep -v "try\|except\|test"

# Funktionen die None/null zurueckgeben koennen (erzwingen Caller-Checks)
grep -rn "-> Optional\[" --include="*.py" backend/app/ | grep -v "test"
grep -rn "| null\|| undefined" --include="*.ts" frontend/src/ | grep -v "test"

# Caller-side null-checks (Symptom fuer schlechtes Error-Design)
grep -rn "if .* is None:\|if .* is not None:" --include="*.py" backend/app/ | wc -l
# >10 = WARNING (viele Stellen muessen auf None pruefen)
```

## Dimension 6: Abstraction Leakage

```bash
# Python: DB-Zugriff ausserhalb von Repository/Persistence-Modulen
grep -rn "supabase\.table\|\.execute()" --include="*.py" backend/ | \
  grep -v "repository\|persistence\|migration\|test\|seed"

# Python: HTTP-Typen ausserhalb von Route-Handlern
grep -rn "HTTPException\|JSONResponse\|Request" --include="*.py" backend/ | \
  grep -v "main\.py\|routes\|api/\|test"

# TypeScript: DB-Zugriff in Components (nicht in hooks/services)
grep -rn "supabase\.\|prisma\." --include="*.tsx" frontend/src/ | \
  grep -v "hooks/\|services/\|lib/\|utils/"

# Framework-Leak: ORM-Typen in Business-Logik
grep -rn "Column\|relationship\|ForeignKey" --include="*.py" backend/ | \
  grep -v "models\.py\|schema\|migration\|test"
```
