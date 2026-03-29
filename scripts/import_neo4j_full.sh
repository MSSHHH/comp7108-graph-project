#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <import-dir> <results-dir> [database-name]"
  exit 1
fi

IMPORT_DIR="$1"
RESULTS_DIR="$2"
DB_NAME="${3:-neo4j}"

mkdir -p "$RESULTS_DIR"

export JAVA_HOME="$(/usr/libexec/java_home -v 21 2>/dev/null || true)"
if [[ -z "${JAVA_HOME}" && -d /opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home ]]; then
  export JAVA_HOME="/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home"
fi
export PATH="${JAVA_HOME}/bin:${PATH}"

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

if command -v brew >/dev/null 2>&1; then
  brew services stop neo4j >/dev/null 2>&1 || true
fi

if command -v neo4j >/dev/null 2>&1; then
  neo4j stop >/dev/null 2>&1 || true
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

if command -v brew >/dev/null 2>&1; then
  brew services start neo4j
else
  neo4j start
fi
