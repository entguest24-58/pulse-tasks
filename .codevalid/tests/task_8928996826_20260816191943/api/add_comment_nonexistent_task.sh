#!/usr/bin/env sh
set -eu

BASE_URL="${BASE_URL:-http://app:6713}"

SUFFIX=$(date +%s%N 2>/dev/null || echo "$RANDOM$RANDOM")

# Given — register user
echo "STEP: Given — register user"

REGISTER_BODY=$(printf '{"email":"notask-%s@test.com","name":"No Task User","password":"Password123!"}' "$SUFFIX")
echo "REQUEST_HEADERS: POST $BASE_URL/api/auth/register Content-Type: application/json"
echo "REQUEST_BODY: $REGISTER_BODY"
REGISTER_RESP=$(curl -s -w '\n%{http_code}' -c "/tmp/cookies-notask-$SUFFIX.txt" \
  -X POST "$BASE_URL/api/auth/register" \
  -H 'Content-Type: application/json' \
  -d "$REGISTER_BODY")
REGISTER_HTTP=$(echo "$REGISTER_RESP" | tail -1)
REGISTER_JSON=$(echo "$REGISTER_RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $REGISTER_HTTP"
echo "RESPONSE_BODY: $REGISTER_JSON"
[ "$REGISTER_HTTP" = "201" ] || { echo "ASSERTION_FAILED: expected HTTP 201 for register, got ${REGISTER_HTTP}"; exit 1; }

# When — attempt to add comment to non-existent task
echo "STEP: When — POST /api/tasks/00000000-0000-0000-0000-000000000000/comments"
COMMENT_BODY='{"body":"A comment on nothing"}'
echo "REQUEST_HEADERS: POST $BASE_URL/api/tasks/00000000-0000-0000-0000-000000000000/comments Content-Type: application/json"
echo "REQUEST_BODY: $COMMENT_BODY"
RESP=$(curl -s -w '\n%{http_code}' \
  -b "/tmp/cookies-notask-$SUFFIX.txt" \
  -X POST "$BASE_URL/api/tasks/00000000-0000-0000-0000-000000000000/comments" \
  -H 'Content-Type: application/json' \
  -d "$COMMENT_BODY")
RESP_HTTP=$(echo "$RESP" | tail -1)
RESP_JSON=$(echo "$RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $RESP_HTTP"
echo "RESPONSE_BODY: $RESP_JSON"

# Then — assert 404 and error
echo "STEP: Then — assert 404 with error 'Task not found'"
[ "$RESP_HTTP" = "404" ] || { echo "ASSERTION_FAILED: expected HTTP 404, got ${RESP_HTTP}"; exit 1; }

GOT_ERROR=$(echo "$RESP_JSON" | jq -r '.error')
[ "$GOT_ERROR" = "Task not found" ] || { echo "ASSERTION_FAILED: expected error 'Task not found', got '$GOT_ERROR'"; exit 1; }

# Cleanup — remove cookie file (no state created beyond registered user)
rm -f "/tmp/cookies-notask-$SUFFIX.txt"

echo "CODEVALID_TEST_ASSERTION_OK:add_comment_nonexistent_task"
