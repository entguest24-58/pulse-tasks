#!/usr/bin/env sh
set -eu

BASE_URL="${BASE_URL:-http://app:6713}"

SUFFIX=$(date +%s%N 2>/dev/null || echo "$RANDOM$RANDOM")

# Given — register user and create task
echo "STEP: Given — register user and create task"

REGISTER_BODY=$(printf '{"email":"comment-ws-%s@test.com","name":"WS Tester","password":"Password123!"}' "$SUFFIX")
echo "REQUEST_HEADERS: POST $BASE_URL/api/auth/register Content-Type: application/json"
echo "REQUEST_BODY: $REGISTER_BODY"
REGISTER_RESP=$(curl -s -w '\n%{http_code}' -c "/tmp/cookies-ws-$SUFFIX.txt" \
  -X POST "$BASE_URL/api/auth/register" \
  -H 'Content-Type: application/json' \
  -d "$REGISTER_BODY")
REGISTER_HTTP=$(echo "$REGISTER_RESP" | tail -1)
REGISTER_JSON=$(echo "$REGISTER_RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $REGISTER_HTTP"
echo "RESPONSE_BODY: $REGISTER_JSON"
[ "$REGISTER_HTTP" = "201" ] || { echo "ASSERTION_FAILED: expected HTTP 201 for register, got ${REGISTER_HTTP}"; exit 1; }

TASK_BODY='{"title":"WS Body Task"}'
echo "REQUEST_HEADERS: POST $BASE_URL/api/tasks Content-Type: application/json"
echo "REQUEST_BODY: $TASK_BODY"
TASK_RESP=$(curl -s -w '\n%{http_code}' \
  -b "/tmp/cookies-ws-$SUFFIX.txt" \
  -c "/tmp/cookies-ws-$SUFFIX.txt" \
  -X POST "$BASE_URL/api/tasks" \
  -H 'Content-Type: application/json' \
  -d "$TASK_BODY")
TASK_HTTP=$(echo "$TASK_RESP" | tail -1)
TASK_JSON=$(echo "$TASK_RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $TASK_HTTP"
echo "RESPONSE_BODY: $TASK_JSON"
[ "$TASK_HTTP" = "201" ] || { echo "ASSERTION_FAILED: expected HTTP 201 for create task, got ${TASK_HTTP}"; exit 1; }
TASK_ID=$(echo "$TASK_JSON" | jq -r '.task.id')
[ -n "$TASK_ID" ] && [ "$TASK_ID" != "null" ] || { echo "ASSERTION_FAILED: task.id not present"; exit 1; }

# When — attempt comment with whitespace-only body
echo "STEP: When — POST /api/tasks/$TASK_ID/comments with whitespace-only body '   '"
COMMENT_BODY='{"body":"   "}'
echo "REQUEST_HEADERS: POST $BASE_URL/api/tasks/$TASK_ID/comments Content-Type: application/json"
echo "REQUEST_BODY: $COMMENT_BODY"
RESP=$(curl -s -w '\n%{http_code}' \
  -b "/tmp/cookies-ws-$SUFFIX.txt" \
  -X POST "$BASE_URL/api/tasks/$TASK_ID/comments" \
  -H 'Content-Type: application/json' \
  -d "$COMMENT_BODY")
RESP_HTTP=$(echo "$RESP" | tail -1)
RESP_JSON=$(echo "$RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $RESP_HTTP"
echo "RESPONSE_BODY: $RESP_JSON"

# Then — assert 400 and error message
echo "STEP: Then — assert 400 with error 'Comment body is required'"
[ "$RESP_HTTP" = "400" ] || { echo "ASSERTION_FAILED: expected HTTP 400, got ${RESP_HTTP}"; exit 1; }

GOT_ERROR=$(echo "$RESP_JSON" | jq -r '.error')
[ "$GOT_ERROR" = "Comment body is required" ] || { echo "ASSERTION_FAILED: expected error 'Comment body is required', got '$GOT_ERROR'"; exit 1; }

# Verify no comment was created
echo "STEP: Then — GET /api/tasks/$TASK_ID/comments and assert empty"
LIST_RESP=$(curl -s -w '\n%{http_code}' \
  -b "/tmp/cookies-ws-$SUFFIX.txt" \
  "$BASE_URL/api/tasks/$TASK_ID/comments")
LIST_HTTP=$(echo "$LIST_RESP" | tail -1)
LIST_JSON=$(echo "$LIST_RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $LIST_HTTP"
echo "RESPONSE_BODY: $LIST_JSON"
[ "$LIST_HTTP" = "200" ] || { echo "ASSERTION_FAILED: expected HTTP 200 for list comments, got ${LIST_HTTP}"; exit 1; }

LIST_COUNT=$(echo "$LIST_JSON" | jq '.comments | length')
[ "$LIST_COUNT" = "0" ] || { echo "ASSERTION_FAILED: expected 0 comments, got $LIST_COUNT"; exit 1; }

# Cleanup — delete task
echo "STEP: Cleanup — DELETE /api/tasks/$TASK_ID"
echo "REQUEST_HEADERS: DELETE $BASE_URL/api/tasks/$TASK_ID"
echo "REQUEST_BODY: (none)"
DEL_CODE=$(curl -s -o /dev/null -w '%{http_code}' \
  -b "/tmp/cookies-ws-$SUFFIX.txt" \
  -X DELETE "$BASE_URL/api/tasks/$TASK_ID")
echo "RESPONSE_HEADERS: HTTP $DEL_CODE"
echo "RESPONSE_BODY: (none — 204)"
[ "$DEL_CODE" = "204" ] || { echo "ASSERTION_FAILED: expected HTTP 204 for delete task, got ${DEL_CODE}"; exit 1; }

rm -f "/tmp/cookies-ws-$SUFFIX.txt"

echo "CODEVALID_TEST_ASSERTION_OK:add_comment_whitespace_only_body"
