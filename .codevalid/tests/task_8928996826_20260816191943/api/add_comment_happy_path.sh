#!/usr/bin/env sh
set -eu

# DEVIATION: plan infra checklist references GET /api/health but actual health endpoint is /health (root level, not under /api mount). Infra already valid; scripts use /api/* for API calls.

BASE_URL="${BASE_URL:-http://app:6713}"

SUFFIX=$(date +%s%N 2>/dev/null || echo "$RANDOM$RANDOM")

# Given — register user A and create a task
echo "STEP: Given — register user and create task"

REGISTER_BODY=$(printf '{"email":"comment-happy-%s@test.com","name":"Happy Tester","password":"Password123!"}' "$SUFFIX")
echo "REQUEST_HEADERS: POST $BASE_URL/api/auth/register Content-Type: application/json"
echo "REQUEST_BODY: $REGISTER_BODY"
REGISTER_RESP=$(curl -s -w '\n%{http_code}' -c "/tmp/cookies-happy-$SUFFIX.txt" \
  -X POST "$BASE_URL/api/auth/register" \
  -H 'Content-Type: application/json' \
  -d "$REGISTER_BODY")
REGISTER_HTTP=$(echo "$REGISTER_RESP" | tail -1)
REGISTER_JSON=$(echo "$REGISTER_RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $REGISTER_HTTP"
echo "RESPONSE_BODY: $REGISTER_JSON"
[ "$REGISTER_HTTP" = "201" ] || { echo "ASSERTION_FAILED: expected HTTP 201 for register, got ${REGISTER_HTTP}"; exit 1; }
USER_ID=$(echo "$REGISTER_JSON" | jq -r '.user.id')
[ -n "$USER_ID" ] && [ "$USER_ID" != "null" ] || { echo "ASSERTION_FAILED: user.id not present in register response"; exit 1; }

TASK_BODY='{"title":"Happy Path Task"}'
echo "REQUEST_HEADERS: POST $BASE_URL/api/tasks Content-Type: application/json"
echo "REQUEST_BODY: $TASK_BODY"
TASK_RESP=$(curl -s -w '\n%{http_code}' \
  -b "/tmp/cookies-happy-$SUFFIX.txt" \
  -c "/tmp/cookies-happy-$SUFFIX.txt" \
  -X POST "$BASE_URL/api/tasks" \
  -H 'Content-Type: application/json' \
  -d "$TASK_BODY")
TASK_HTTP=$(echo "$TASK_RESP" | tail -1)
TASK_JSON=$(echo "$TASK_RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $TASK_HTTP"
echo "RESPONSE_BODY: $TASK_JSON"
[ "$TASK_HTTP" = "201" ] || { echo "ASSERTION_FAILED: expected HTTP 201 for create task, got ${TASK_HTTP}"; exit 1; }
TASK_ID=$(echo "$TASK_JSON" | jq -r '.task.id')
[ -n "$TASK_ID" ] && [ "$TASK_ID" != "null" ] || { echo "ASSERTION_FAILED: task.id not present in create task response"; exit 1; }

# When — add comment
echo "STEP: When — POST /api/tasks/$TASK_ID/comments"
COMMENT_BODY='{"body":"This is a test comment"}'
echo "REQUEST_HEADERS: POST $BASE_URL/api/tasks/$TASK_ID/comments Content-Type: application/json"
echo "REQUEST_BODY: $COMMENT_BODY"
COMMENT_RESP=$(curl -s -w '\n%{http_code}' \
  -b "/tmp/cookies-happy-$SUFFIX.txt" \
  -X POST "$BASE_URL/api/tasks/$TASK_ID/comments" \
  -H 'Content-Type: application/json' \
  -d "$COMMENT_BODY")
COMMENT_HTTP=$(echo "$COMMENT_RESP" | tail -1)
COMMENT_JSON=$(echo "$COMMENT_RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $COMMENT_HTTP"
echo "RESPONSE_BODY: $COMMENT_JSON"

# Then — assert 201 and response fields
echo "STEP: Then — assert 201 and comment fields"
[ "$COMMENT_HTTP" = "201" ] || { echo "ASSERTION_FAILED: expected HTTP 201 for add comment, got ${COMMENT_HTTP}"; exit 1; }

COMMENT_ID=$(echo "$COMMENT_JSON" | jq -r '.comment.id')
[ -n "$COMMENT_ID" ] && [ "$COMMENT_ID" != "null" ] || { echo "ASSERTION_FAILED: comment.id not present or null"; exit 1; }

GOT_TASK_ID=$(echo "$COMMENT_JSON" | jq -r '.comment.taskId')
[ "$GOT_TASK_ID" = "$TASK_ID" ] || { echo "ASSERTION_FAILED: comment.taskId expected '$TASK_ID' got '$GOT_TASK_ID'"; exit 1; }

GOT_BODY=$(echo "$COMMENT_JSON" | jq -r '.comment.body')
[ "$GOT_BODY" = "This is a test comment" ] || { echo "ASSERTION_FAILED: comment.body expected 'This is a test comment' got '$GOT_BODY'"; exit 1; }

GOT_CREATED_AT=$(echo "$COMMENT_JSON" | jq -r '.comment.createdAt')
echo "$GOT_CREATED_AT" | grep -qE '^[0-9]{4}-[0-9]{2}-[0-9]{2}T' || { echo "ASSERTION_FAILED: comment.createdAt '$GOT_CREATED_AT' does not match ISO 8601 pattern"; exit 1; }

# Fetch comment list and verify
echo "STEP: Then — GET /api/tasks/$TASK_ID/comments and verify list"
LIST_RESP=$(curl -s -w '\n%{http_code}' \
  -b "/tmp/cookies-happy-$SUFFIX.txt" \
  "$BASE_URL/api/tasks/$TASK_ID/comments")
LIST_HTTP=$(echo "$LIST_RESP" | tail -1)
LIST_JSON=$(echo "$LIST_RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $LIST_HTTP"
echo "RESPONSE_BODY: $LIST_JSON"
[ "$LIST_HTTP" = "200" ] || { echo "ASSERTION_FAILED: expected HTTP 200 for list comments, got ${LIST_HTTP}"; exit 1; }

LIST_COUNT=$(echo "$LIST_JSON" | jq '.comments | length')
[ "$LIST_COUNT" = "1" ] || { echo "ASSERTION_FAILED: expected 1 comment in list, got $LIST_COUNT"; exit 1; }

LIST_COMMENT_ID=$(echo "$LIST_JSON" | jq -r '.comments[0].id')
[ "$LIST_COMMENT_ID" = "$COMMENT_ID" ] || { echo "ASSERTION_FAILED: list comment.id expected '$COMMENT_ID' got '$LIST_COMMENT_ID'"; exit 1; }

LIST_COMMENT_BODY=$(echo "$LIST_JSON" | jq -r '.comments[0].body')
[ "$LIST_COMMENT_BODY" = "This is a test comment" ] || { echo "ASSERTION_FAILED: list comment.body expected 'This is a test comment' got '$LIST_COMMENT_BODY'"; exit 1; }

# Cleanup — delete task
echo "STEP: Cleanup — DELETE /api/tasks/$TASK_ID"
echo "REQUEST_HEADERS: DELETE $BASE_URL/api/tasks/$TASK_ID"
echo "REQUEST_BODY: (none)"
DEL_CODE=$(curl -s -o /dev/null -w '%{http_code}' \
  -b "/tmp/cookies-happy-$SUFFIX.txt" \
  -X DELETE "$BASE_URL/api/tasks/$TASK_ID")
echo "RESPONSE_HEADERS: HTTP $DEL_CODE"
echo "RESPONSE_BODY: (none — 204)"
[ "$DEL_CODE" = "204" ] || { echo "ASSERTION_FAILED: expected HTTP 204 for delete task, got ${DEL_CODE}"; exit 1; }

rm -f "/tmp/cookies-happy-$SUFFIX.txt"

echo "CODEVALID_TEST_ASSERTION_OK:add_comment_happy_path"
