#!/bin/bash
# System Architecture Audit - Automated Checks v2.0
# Usage: ./system-audit.sh [frontend_path] [backend_path]
# Returns: exit 0 (pass), exit 1 (fail)

set -e

FRONTEND=${1:-"frontend/src"}
BACKEND=${2:-"backend"}

echo "=== System Architecture Audit v2.0 ==="
echo "Frontend: $FRONTEND"
echo "Backend: $BACKEND"
echo "Date: $(date)"
echo ""

ISSUES=0
WARNINGS=0
DETAILS=""

# Helper function
add_detail() {
  DETAILS="$DETAILS\n$1"
}

# Dim 1: Frontend DB Writes
echo "Checking Dimension 1: Responsibility Distribution..."
FRONTEND_WRITES=$(grep -rn "supabase.*\.\(insert\|update\|delete\|upsert\)(" "$FRONTEND" 2>/dev/null | grep -v "test\|spec\|mock" | wc -l || echo 0)
if [ "$FRONTEND_WRITES" -gt 3 ]; then
  echo "  🔴 CRITICAL: $FRONTEND_WRITES Frontend DB-Writes (>3)"
  add_detail "Dim1: $(grep -rn 'supabase.*\.\(insert\|update\|delete\|upsert\)(' "$FRONTEND" 2>/dev/null | grep -v 'test\|spec\|mock' | head -5)"
  ((ISSUES++))
elif [ "$FRONTEND_WRITES" -gt 0 ]; then
  echo "  🟡 WARNING: $FRONTEND_WRITES Frontend DB-Writes (prüfe RLS)"
  ((WARNINGS++))
else
  echo "  🟢 PASS: Keine Frontend DB-Writes"
fi

# Dim 2: Long Timeouts
echo "Checking Dimension 2: Timeout & Failure Handling..."
LONG_TIMEOUTS=$(grep -rn "timeout.*[6-9][0-9]\{4,\}\|TIMEOUT.*[6-9][0-9]\{4,\}" "$FRONTEND" 2>/dev/null | wc -l || echo 0)
if [ "$LONG_TIMEOUTS" -gt 0 ]; then
  echo "  🔴 CRITICAL: $LONG_TIMEOUTS Timeouts >60s gefunden"
  add_detail "Dim2: $(grep -rn 'timeout.*[6-9][0-9]\{4,\}' "$FRONTEND" 2>/dev/null | head -3)"
  ((ISSUES++))
else
  echo "  🟢 PASS: Keine kritischen Timeouts"
fi

MEDIUM_TIMEOUTS=$(grep -rn "timeout.*[3-5][0-9]\{4\}" "$FRONTEND" 2>/dev/null | wc -l || echo 0)
if [ "$MEDIUM_TIMEOUTS" -gt 0 ]; then
  echo "  🟡 WARNING: $MEDIUM_TIMEOUTS Timeouts 30-60s (prüfe Retry-Logik)"
  ((WARNINGS++))
fi

# Dim 3: State Management - Status Writes im Frontend
echo "Checking Dimension 3: State Management Location..."
STATUS_WRITES=$(grep -rn "\.update.*status\|status:.*generating\|status:.*pending" "$FRONTEND" 2>/dev/null | grep -v "test\|spec\|mock\|type\|interface" | wc -l || echo 0)
if [ "$STATUS_WRITES" -gt 0 ]; then
  echo "  🔴 CRITICAL: $STATUS_WRITES Status-Writes im Frontend"
  add_detail "Dim3: $(grep -rn '\.update.*status' "$FRONTEND" 2>/dev/null | grep -v 'test\|spec\|mock' | head -3)"
  ((ISSUES++))
else
  echo "  🟢 PASS: Keine Status-Writes im Frontend"
fi

# Dim 4: API Contract - Check for large sync responses
echo "Checking Dimension 4: API Contract Symmetry..."
SYNC_WAITS=$(grep -rn "await fetch.*\|await axios" "$FRONTEND" 2>/dev/null | grep -v "test\|spec" | wc -l || echo 0)
REALTIME_SUBS=$(grep -rn "supabase.*channel\|subscribe\|onSnapshot\|useSubscription" "$FRONTEND" 2>/dev/null | wc -l || echo 0)
if [ "$SYNC_WAITS" -gt 10 ] && [ "$REALTIME_SUBS" -eq 0 ]; then
  echo "  🟡 WARNING: $SYNC_WAITS sync API calls, aber keine Realtime-Subscriptions"
  ((WARNINGS++))
else
  echo "  🟢 PASS: API Contract scheint ausgewogen"
fi

# Dim 5: Data Flow Direction
echo "Checking Dimension 5: Data Flow Direction..."
# Already covered by Dim 1, additional business logic check
BIZ_LOGIC=$(grep -rn "if.*score.*update\|if.*result.*status" "$FRONTEND" 2>/dev/null | grep -v "test\|spec" | wc -l || echo 0)
if [ "$BIZ_LOGIC" -gt 0 ]; then
  echo "  🟡 WARNING: $BIZ_LOGIC potenzielle Business-Logic im Frontend"
  ((WARNINGS++))
else
  echo "  🟢 PASS: Keine Business-Logic im Frontend erkannt"
fi

# Dim 6: Backend Validation
echo "Checking Dimension 6: Validation Boundaries..."
if [ -d "$BACKEND" ]; then
  ENDPOINTS=$(grep -rn "@app\.\(get\|post\|put\|delete\)\|router\.\(get\|post\|put\|delete\)\|@Get\|@Post\|@Put\|@Delete" "$BACKEND" 2>/dev/null | wc -l || echo 0)
  VALIDATIONS=$(grep -rn "HTTPException\|raise.*Validation\|validator\|Depends\|@IsString\|@IsNumber\|class-validator" "$BACKEND" 2>/dev/null | wc -l || echo 0)

  if [ "$ENDPOINTS" -gt 0 ]; then
    COVERAGE=$((VALIDATIONS * 100 / ENDPOINTS))
    if [ "$COVERAGE" -lt 70 ]; then
      echo "  🔴 CRITICAL: Backend Validation Coverage ~${COVERAGE}% (<70%)"
      ((ISSUES++))
    elif [ "$COVERAGE" -lt 90 ]; then
      echo "  🟡 WARNING: Backend Validation Coverage ~${COVERAGE}% (<90%)"
      ((WARNINGS++))
    else
      echo "  🟢 PASS: Backend Validation Coverage ~${COVERAGE}%"
    fi
  else
    echo "  ⚪ SKIP: Keine Endpoints im Backend gefunden"
  fi
else
  echo "  ⚪ SKIP: Backend-Verzeichnis nicht gefunden"
fi

# Dim 7: Configuration vs Code
echo "Checking Dimension 7: Configuration vs Code..."
HARDCODED=$(grep -rn "MODEL.*=.*['\"]claude\|MODEL.*=.*['\"]gpt\|TIMEOUT.*=.*[0-9]\{5\}\|API_KEY.*=.*['\"]sk-" "$BACKEND" "$FRONTEND" 2>/dev/null | grep -v "\.env\|config\|ENV\|process\.env\|os\.getenv" | wc -l || echo 0)
if [ "$HARDCODED" -gt 5 ]; then
  echo "  🔴 CRITICAL: $HARDCODED Hardcoded Configs (>5)"
  ((ISSUES++))
elif [ "$HARDCODED" -gt 0 ]; then
  echo "  🟡 WARNING: $HARDCODED Hardcoded Configs"
  ((WARNINGS++))
else
  echo "  🟢 PASS: Configs externalisiert"
fi

# Summary
echo ""
echo "========================================"
echo "           AUDIT SUMMARY"
echo "========================================"
echo "🔴 Critical Issues: $ISSUES"
echo "🟡 Warnings: $WARNINGS"
echo ""

if [ -n "$DETAILS" ]; then
  echo "Details:"
  echo -e "$DETAILS"
  echo ""
fi

if [ "$ISSUES" -gt 0 ]; then
  echo "❌ AUDIT FAILED - Fix critical issues before merge"
  exit 1
elif [ "$WARNINGS" -gt 0 ]; then
  echo "⚠️  AUDIT PASSED WITH WARNINGS - Review before merge"
  exit 0
else
  echo "✅ AUDIT PASSED - All quality gates met"
  exit 0
fi
