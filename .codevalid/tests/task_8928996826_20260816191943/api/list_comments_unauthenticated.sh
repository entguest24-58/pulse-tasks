#!/usr/bin/env sh
set -eu

# DEVIATION: plan used http://localhost:6713; scripts run inside Docker so BASE_URL defaults to http://app:6713.
BASE_URL="${BASE_URL:-http://app:6713}"

echo "STEP: When — send unauthenticated GET request (no cookie jar, no Authorization header)"
echo "REQUEST_HEADERS: (none — no auth)"
RESPONSE=$(curl -s -w '\n%{http_code}' \
  "$BASE_URL/tasks/nonexistent-task-id/comments")
HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | sed '$d')
echo "RESPONSE_HEADERS: HTTP $HTTP_CODE"
echo "RESPONSE_BODY: $BODY"

echo "STEP: Then — assert 401 status"
[ "$HTTP_CODE" = "401" ] || { echo "ASSERTION_FAILED: expected HTTP 401 got ${HTTP_CODE} — $BODY"; exit 1; }

echo "STEP: Then — assert error payload"
ERROR=$(echo "$BODY" | jq -r '.error')
[ "$ERROR" = "Authentication required" ] || { echo "ASSERTION_FAILED: expected 'Authentication required' got '$ERROR'"; exit 1; }

echo "CODEVALID_TEST_ASSERTION_OK:list_comments_unauthenticated"
