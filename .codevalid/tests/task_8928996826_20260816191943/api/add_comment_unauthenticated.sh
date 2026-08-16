#!/usr/bin/env sh
set -eu

BASE_URL="${BASE_URL:-http://app:6713}"

# When — send request with no cookies
echo "STEP: When — POST /api/tasks/00000000-0000-0000-0000-000000000000/comments with no auth"
COMMENT_BODY='{"body":"Unauthenticated comment"}'
echo "REQUEST_HEADERS: POST $BASE_URL/api/tasks/00000000-0000-0000-0000-000000000000/comments Content-Type: application/json"
echo "REQUEST_BODY: $COMMENT_BODY"
RESP=$(curl -s -w '\n%{http_code}' \
  -X POST "$BASE_URL/api/tasks/00000000-0000-0000-0000-000000000000/comments" \
  -H 'Content-Type: application/json' \
  -d "$COMMENT_BODY")
RESP_HTTP=$(echo "$RESP" | tail -1)
RESP_JSON=$(echo "$RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $RESP_HTTP"
echo "RESPONSE_BODY: $RESP_JSON"

# Then — assert 401 and error
echo "STEP: Then — assert 401 with error 'Authentication required'"
[ "$RESP_HTTP" = "401" ] || { echo "ASSERTION_FAILED: expected HTTP 401, got ${RESP_HTTP}"; exit 1; }

GOT_ERROR=$(echo "$RESP_JSON" | jq -r '.error')
[ "$GOT_ERROR" = "Authentication required" ] || { echo "ASSERTION_FAILED: expected error 'Authentication required', got '$GOT_ERROR'"; exit 1; }

# No cleanup needed — no state was created
echo "CODEVALID_TEST_ASSERTION_OK:add_comment_unauthenticated"
