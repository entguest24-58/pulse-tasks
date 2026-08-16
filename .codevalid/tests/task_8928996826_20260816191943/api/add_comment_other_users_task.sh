#!/usr/bin/env sh
set -eu

BASE_URL="${BASE_URL:-http://app:6713}"

SUFFIX=$(date +%s%N 2>/dev/null || echo "$RANDOM$RANDOM")

# Given — register user A, create task; register user B
echo "STEP: Given — register user A and create task"

OWNER_BODY=$(printf '{"email":"owner-%s@test.com","name":"Task Owner","password":"Password123!"}' "$SUFFIX")
echo "REQUEST_HEADERS: POST $BASE_URL/api/auth/register Content-Type: application/json"
echo "REQUEST_BODY: $OWNER_BODY"
OWNER_RESP=$(curl -s -w '\n%{http_code}' -c "/tmp/cookies-owner-$SUFFIX.txt" \
  -X POST "$BASE_URL/api/auth/register" \
  -H 'Content-Type: application/json' \
  -d "$OWNER_BODY")
OWNER_HTTP=$(echo "$OWNER_RESP" | tail -1)
OWNER_JSON=$(echo "$OWNER_RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $OWNER_HTTP"
echo "RESPONSE_BODY: $OWNER_JSON"
[ "$OWNER_HTTP" = "201" ] || { echo "ASSERTION_FAILED: expected HTTP 201 for register user A, got ${OWNER_HTTP}"; exit 1; }

TASK_BODY='{"title":"Owner Task"}'
echo "REQUEST_HEADERS: POST $BASE_URL/api/tasks Content-Type: application/json"
echo "REQUEST_BODY: $TASK_BODY"
TASK_RESP=$(curl -s -w '\n%{http_code}' \
  -b "/tmp/cookies-owner-$SUFFIX.txt" \
  -c "/tmp/cookies-owner-$SUFFIX.txt" \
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

echo "STEP: Given — register user B"
OTHER_BODY=$(printf '{"email":"other-%s@test.com","name":"Other User","password":"Password123!"}' "$SUFFIX")
echo "REQUEST_HEADERS: POST $BASE_URL/api/auth/register Content-Type: application/json"
echo "REQUEST_BODY: $OTHER_BODY"
OTHER_RESP=$(curl -s -w '\n%{http_code}' -c "/tmp/cookies-other-$SUFFIX.txt" \
  -X POST "$BASE_URL/api/auth/register" \
  -H 'Content-Type: application/json' \
  -d "$OTHER_BODY")
OTHER_HTTP=$(echo "$OTHER_RESP" | tail -1)
OTHER_JSON=$(echo "$OTHER_RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $OTHER_HTTP"
echo "RESPONSE_BODY: $OTHER_JSON"
[ "$OTHER_HTTP" = "201" ] || { echo "ASSERTION_FAILED: expected HTTP 201 for register user B, got ${OTHER_HTTP}"; exit 1; }

# When — user B attempts to post comment on user A's task
echo "STEP: When — user B POST /api/tasks/$TASK_ID/comments (user A's task)"
COMMENT_BODY='{"body":"Unauthorized comment"}'
echo "REQUEST_HEADERS: POST $BASE_URL/api/tasks/$TASK_ID/comments Content-Type: application/json"
echo "REQUEST_BODY: $COMMENT_BODY"
RESP=$(curl -s -w '\n%{http_code}' \
  -b "/tmp/cookies-other-$SUFFIX.txt" \
  -X POST "$BASE_URL/api/tasks/$TASK_ID/comments" \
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

# Verify no comment leaked — user A checks their task's comments
echo "STEP: Then — user A GET /api/tasks/$TASK_ID/comments and assert empty"
LIST_RESP=$(curl -s -w '\n%{http_code}' \
  -b "/tmp/cookies-owner-$SUFFIX.txt" \
  "$BASE_URL/api/tasks/$TASK_ID/comments")
LIST_HTTP=$(echo "$LIST_RESP" | tail -1)
LIST_JSON=$(echo "$LIST_RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $LIST_HTTP"
echo "RESPONSE_BODY: $LIST_JSON"
[ "$LIST_HTTP" = "200" ] || { echo "ASSERTION_FAILED: expected HTTP 200 for list comments (owner), got ${LIST_HTTP}"; exit 1; }

LIST_COUNT=$(echo "$LIST_JSON" | jq '.comments | length')
[ "$LIST_COUNT" = "0" ] || { echo "ASSERTION_FAILED: expected 0 comments on owner task, got $LIST_COUNT"; exit 1; }

# Cleanup — user A deletes task
echo "STEP: Cleanup — user A DELETE /api/tasks/$TASK_ID"
echo "REQUEST_HEADERS: DELETE $BASE_URL/api/tasks/$TASK_ID"
echo "REQUEST_BODY: (none)"
DEL_CODE=$(curl -s -o /dev/null -w '%{http_code}' \
  -b "/tmp/cookies-owner-$SUFFIX.txt" \
  -X DELETE "$BASE_URL/api/tasks/$TASK_ID")
echo "RESPONSE_HEADERS: HTTP $DEL_CODE"
echo "RESPONSE_BODY: (none — 204)"
[ "$DEL_CODE" = "204" ] || { echo "ASSERTION_FAILED: expected HTTP 204 for delete task, got ${DEL_CODE}"; exit 1; }

rm -f "/tmp/cookies-owner-$SUFFIX.txt" "/tmp/cookies-other-$SUFFIX.txt"

echo "CODEVALID_TEST_ASSERTION_OK:add_comment_other_users_task"
