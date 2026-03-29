#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <results-dir> [database-name] [neo4j-user] [neo4j-password]"
  exit 1
fi

RESULTS_DIR="$1"
DB_NAME="${2:-neo4j}"
QUERY_FILE="$(cd "$(dirname "$0")" && pwd)/verify_neo4j.cypher"
OUTPUT_FILE="$RESULTS_DIR/verification_output.txt"
NEO4J_USER="${3:-${NEO4J_USER:-neo4j}}"
NEO4J_PASSWORD="${4:-${NEO4J_PASSWORD:-}}"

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

if ! command -v cypher-shell >/dev/null 2>&1; then
  echo "cypher-shell not found in PATH" >&2
  exit 1
fi

if [[ -z "$NEO4J_PASSWORD" ]]; then
  echo "Neo4j password is required. Set NEO4J_PASSWORD or pass it as the 4th argument." >&2
  exit 1
fi

{
  echo "=== verification started at $(date) ==="
  cypher-shell -u "$NEO4J_USER" -p "$NEO4J_PASSWORD" -d "$DB_NAME" --format plain < "$QUERY_FILE"
  echo "=== verification finished at $(date) ==="
} | tee "$OUTPUT_FILE"
