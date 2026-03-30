# Automation Script & CI/CD Integration

## Automation Script

Speichere als `scripts/system-audit.sh` für CI/CD Integration:

```bash
#!/bin/bash
# System Architecture Audit - Automated Checks
# Usage: ./system-audit.sh [frontend_path] [backend_path]

FRONTEND=${1:-"frontend/src"}
BACKEND=${2:-"backend"}

echo "=== System Architecture Audit v2.0 ==="
echo "Frontend: $FRONTEND"
echo "Backend: $BACKEND"
echo ""

ISSUES=0
WARNINGS=0

# Dim 1: Frontend DB Writes
FRONTEND_WRITES=$(grep -rn "supabase.*\.\(insert\|update\|delete\|upsert\)(" "$FRONTEND" 2>/dev/null | wc -l)
if [ "$FRONTEND_WRITES" -gt 3 ]; then
  echo "🔴 CRITICAL: $FRONTEND_WRITES Frontend DB-Writes (>3)"
  ((ISSUES++))
elif [ "$FRONTEND_WRITES" -gt 0 ]; then
  echo "🟡 WARNING: $FRONTEND_WRITES Frontend DB-Writes (check RLS)"
  ((WARNINGS++))
else
  echo "🟢 PASS: Keine Frontend DB-Writes"
fi

# Dim 2: Long Timeouts
LONG_TIMEOUTS=$(grep -rn "timeout.*[6-9][0-9]\{4,\}\|TIMEOUT.*[6-9][0-9]\{4,\}" "$FRONTEND" 2>/dev/null | wc -l)
if [ "$LONG_TIMEOUTS" -gt 0 ]; then
  echo "🔴 CRITICAL: $LONG_TIMEOUTS Timeouts >60s gefunden"
  ((ISSUES++))
fi

MEDIUM_TIMEOUTS=$(grep -rn "timeout.*[3-5][0-9]\{4\}" "$FRONTEND" 2>/dev/null | wc -l)
if [ "$MEDIUM_TIMEOUTS" -gt 0 ]; then
  echo "🟡 WARNING: $MEDIUM_TIMEOUTS Timeouts 30-60s gefunden"
  ((WARNINGS++))
fi

# Dim 3: Status Writes im Frontend
STATUS_WRITES=$(grep -rn "\.update.*status\|status:.*['\"]" "$FRONTEND" 2>/dev/null | grep -v "test\|spec\|mock" | wc -l)
if [ "$STATUS_WRITES" -gt 0 ]; then
  echo "🔴 CRITICAL: $STATUS_WRITES Status-Writes im Frontend"
  ((ISSUES++))
else
  echo "🟢 PASS: Keine Status-Writes im Frontend"
fi

# Dim 6: Backend Validation
ENDPOINTS=$(grep -rn "@app\.\(get\|post\|put\|delete\)\|router\.\(get\|post\|put\|delete\)" "$BACKEND" 2>/dev/null | wc -l)
VALIDATIONS=$(grep -rn "HTTPException\|raise.*Validation\|validator\|Depends" "$BACKEND" 2>/dev/null | wc -l)
if [ "$ENDPOINTS" -gt 0 ]; then
  COVERAGE=$((VALIDATIONS * 100 / ENDPOINTS))
  if [ "$COVERAGE" -lt 70 ]; then
    echo "🔴 CRITICAL: Backend Validation Coverage ~${COVERAGE}% (<70%)"
    ((ISSUES++))
  elif [ "$COVERAGE" -lt 90 ]; then
    echo "🟡 WARNING: Backend Validation Coverage ~${COVERAGE}% (<90%)"
    ((WARNINGS++))
  else
    echo "🟢 PASS: Backend Validation Coverage ~${COVERAGE}%"
  fi
fi

# Dim 7: Hardcoded Configs
HARDCODED=$(grep -rn "MODEL.*=.*['\"]claude\|MODEL.*=.*['\"]gpt\|TIMEOUT.*=.*[0-9]\{5\}" "$BACKEND" 2>/dev/null | grep -v "\.env\|config\|ENV" | wc -l)
if [ "$HARDCODED" -gt 5 ]; then
  echo "🔴 CRITICAL: $HARDCODED Hardcoded Configs (>5)"
  ((ISSUES++))
elif [ "$HARDCODED" -gt 0 ]; then
  echo "🟡 WARNING: $HARDCODED Hardcoded Configs"
  ((WARNINGS++))
else
  echo "🟢 PASS: Keine Hardcoded Configs"
fi

echo ""
echo "=== Summary ==="
echo "🔴 Critical Issues: $ISSUES"
echo "🟡 Warnings: $WARNINGS"

if [ "$ISSUES" -gt 0 ]; then
  echo "❌ AUDIT FAILED"
  exit 1
elif [ "$WARNINGS" -gt 0 ]; then
  echo "⚠️ AUDIT PASSED WITH WARNINGS"
  exit 0
else
  echo "✅ AUDIT PASSED"
  exit 0
fi
```

---

## CI/CD Integration (GitHub Actions)

```yaml
# .github/workflows/architecture-audit.yml
name: Architecture Audit
on: [pull_request]

jobs:
  audit:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Run System Architecture Audit
        run: |
          chmod +x scripts/system-audit.sh
          ./system-audit.sh frontend/src backend
```
