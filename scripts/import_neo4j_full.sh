#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <import-dir> <results-dir> [database-name]"
  exit 1
fi

IMPORT_DIR="$1"
RESULTS_DIR="$2"
DB_NAME="${3:-neo4j}"
NEO4J_START_CMD="${NEO4J_START_CMD:-}"
NEO4J_STOP_CMD="${NEO4J_STOP_CMD:-}"
NEO4J_READY_URL="${NEO4J_READY_URL:-http://localhost:7474}"
NEO4J_WAIT_TIMEOUT="${NEO4J_WAIT_TIMEOUT:-60}"

mkdir -p "$RESULTS_DIR"

if [[ -z "${JAVA_HOME:-}" ]]; then
  if command -v /usr/libexec/java_home >/dev/null 2>&1; then
    export JAVA_HOME="$(/usr/libexec/java_home -v 21 2>/dev/null || true)"
  elif [[ -d /opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home ]]; then
    export JAVA_HOME="/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home"
  fi
fi
if [[ -n "${JAVA_HOME:-}" ]]; then
  export PATH="${JAVA_HOME}/bin:${PATH}"
fi

ACCOUNTS_CSV="$IMPORT_DIR/accounts.csv"
TXNS_CSV="$IMPORT_DIR/transactions.csv"
IMPORT_LOG="$RESULTS_DIR/neo4j_admin_import.log"

if [[ ! -f "$ACCOUNTS_CSV" || ! -f "$TXNS_CSV" ]]; then
  echo "Missing accounts.csv or transactions.csv under $IMPORT_DIR" >&2
  exit 1
fi

if ! command -v neo4j-admin >/dev/null 2>&1; then
  echo "neo4j-admin not found in PATH" >&2
  exit 1
fi

if [[ -z "$NEO4J_STOP_CMD" && "$(command -v neo4j || true)" != "" ]]; then
  NEO4J_STOP_CMD="neo4j stop"
fi

if [[ -n "$NEO4J_STOP_CMD" ]]; then
  bash -lc "$NEO4J_STOP_CMD" >/dev/null 2>&1 || true
fi

START_TS="$(date +%s)"

{
  echo "=== neo4j-admin import started at $(date) ==="
  echo "Database: $DB_NAME"
  echo "Import dir: $IMPORT_DIR"
  echo "Accounts CSV: $ACCOUNTS_CSV"
  echo "Transactions CSV: $TXNS_CSV"
  neo4j-admin database import full "$DB_NAME" \
    --overwrite-destination=true \
    --nodes="$ACCOUNTS_CSV" \
    --relationships="$TXNS_CSV"
  echo "=== neo4j-admin import finished at $(date) ==="
} 2>&1 | tee "$IMPORT_LOG"

END_TS="$(date +%s)"
echo "$((END_TS - START_TS))" > "$RESULTS_DIR/neo4j_admin_import_seconds.txt"

if [[ -z "$NEO4J_START_CMD" && "$(command -v neo4j || true)" != "" ]]; then
  NEO4J_START_CMD="neo4j start"
fi

if [[ -z "$NEO4J_START_CMD" ]]; then
  echo "No Neo4j start command configured." >&2
  echo "Set NEO4J_START_CMD (for example 'neo4j start' or your service manager command) and rerun." >&2
  exit 1
fi

bash -lc "$NEO4J_START_CMD"

READY_CHECK_SCRIPT='import sys, urllib.request
url = sys.argv[1]
try:
    with urllib.request.urlopen(url, timeout=2) as resp:
        sys.exit(0 if 200 <= resp.status < 500 else 1)
except Exception:
    sys.exit(1)'

deadline=$((SECONDS + NEO4J_WAIT_TIMEOUT))
until python3 -c "$READY_CHECK_SCRIPT" "$NEO4J_READY_URL"; do
  if (( SECONDS >= deadline )); then
    echo "Neo4j did not become ready within ${NEO4J_WAIT_TIMEOUT}s at ${NEO4J_READY_URL}" >&2
    exit 1
  fi
  sleep 2
done

echo "Neo4j is ready at ${NEO4J_READY_URL}"
