#!/usr/bin/env bash
set -euo pipefail

TEMPO_URL="${TEMPO_URL:-http://localhost:3200}"

echo "Searching for traces from envoy-rbac-demo..."
echo

# Search for recent traces using Tempo's v2 search API
RESPONSE=$(curl -s "${TEMPO_URL}/api/search" \
  --data-urlencode "q={resource.service.name=\"envoy-rbac-demo\"}" \
  --data-urlencode "limit=5")

TRACE_IDS=$(echo "$RESPONSE" | jq -r '.traces[]?.traceID // empty' 2>/dev/null)

if [ -z "$TRACE_IDS" ]; then
  echo "No traces found yet. Make some requests first:"
  echo "  curl localhost:10000/allowed"
  echo "  curl localhost:10000/denied"
  echo
  echo "Then wait a few seconds and try again."
  exit 0
fi

echo "Found traces. Fetching details..."
echo

for TRACE_ID in $TRACE_IDS; do
  echo "=== Trace: ${TRACE_ID} ==="
  TRACE=$(curl -s "${TEMPO_URL}/api/traces/${TRACE_ID}")

  # Extract span attributes, focusing on rbac.* tags
  echo "$TRACE" | jq -r '
    .batches[]?.scopeSpans[]?.spans[]? |
    {
      operation: .name,
      rbac_decision: ((.attributes // [])[] | select(.key == "rbac.decision") | .value.stringValue),
      rbac_policy_id: ((.attributes // [])[] | select(.key == "rbac.policy_id") | .value.stringValue)
    }
  ' 2>/dev/null || echo "(could not parse trace)"

  echo
done
