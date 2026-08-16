#!/usr/bin/env sh
set -eu

BASE_URL="${BASE_URL:-http://app:6713}"

SUFFIX=$(date +%s%N 2>/dev/null || echo "$RANDOM$RANDOM")

# Given — register user and create task
echo "STEP: Given — register user and create task"

REGISTER_BODY=$(printf '{"email":"cascade-%s@test.com","name":"Cascade Tester","password":"Password123!"}' "$SUFFIX")
echo "REQUEST_HEADERS: POST $BASE_URL/api/auth/register Content-Type: application/json"
echo "REQUEST_BODY: $REGISTER_BODY"
REGISTER_RESP=$(curl -s -w '\n%{http_code}' -c "/tmp/cookies-cascade-$SUFFIX.txt" \
  -X POST "$BASE_URL/api/auth/register" \
  -H 'Content-Type: application/json' \
  -d "$REGISTER_BODY")
REGISTER_HTTP=$(echo "$REGISTER_RESP" | tail -1)
REGISTER_JSON=$(echo "$REGISTER_RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $REGISTER_HTTP"
echo "RESPONSE_BODY: $REGISTER_JSON"
[ "$REGISTER_HTTP" = "201" ] || { echo "ASSERTION_FAILED: expected HTTP 201 for register, got ${REGISTER_HTTP}"; exit 1; }

TASK_BODY='{"title":"Task To Delete"}'
echo "REQUEST_HEADERS: POST $BASE_URL/api/tasks Content-Type: application/json"
echo "REQUEST_BODY: $TASK_BODY"
TASK_RESP=$(curl -s -w '\n%{http_code}' \
  -b "/tmp/cookies-cascade-$SUFFIX.txt" \
  -c "/tmp/cookies-cascade-$SUFFIX.txt" \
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

# Add first comment
echo "STEP: Given — add first comment"
C1_BODY='{"body":"First comment"}'
echo "REQUEST_HEADERS: POST $BASE_URL/api/tasks/$TASK_ID/comments Content-Type: application/json"
echo "REQUEST_BODY: $C1_BODY"
C1_RESP=$(curl -s -w '\n%{http_code}' \
  -b "/tmp/cookies-cascade-$SUFFIX.txt" \
  -X POST "$BASE_URL/api/tasks/$TASK_ID/comments" \
  -H 'Content-Type: application/json' \
  -d "$C1_BODY")
C1_HTTP=$(echo "$C1_RESP" | tail -1)
C1_JSON=$(echo "$C1_RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $C1_HTTP"
echo "RESPONSE_BODY: $C1_JSON"
[ "$C1_HTTP" = "201" ] || { echo "ASSERTION_FAILED: expected HTTP 201 for first comment, got ${C1_HTTP}"; exit 1; }

# Add second comment
echo "STEP: Given — add second comment"
C2_BODY='{"body":"Second comment"}'
echo "REQUEST_HEADERS: POST $BASE_URL/api/tasks/$TASK_ID/comments Content-Type: application/json"
echo "REQUEST_BODY: $C2_BODY"
C2_RESP=$(curl -s -w '\n%{http_code}' \
  -b "/tmp/cookies-cascade-$SUFFIX.txt" \
  -X POST "$BASE_URL/api/tasks/$TASK_ID/comments" \
  -H 'Content-Type: application/json' \
  -d "$C2_BODY")
C2_HTTP=$(echo "$C2_RESP" | tail -1)
C2_JSON=$(echo "$C2_RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $C2_HTTP"
echo "RESPONSE_BODY: $C2_JSON"
[ "$C2_HTTP" = "201" ] || { echo "ASSERTION_FAILED: expected HTTP 201 for second comment, got ${C2_HTTP}"; exit 1; }

# When — delete the task
echo "STEP: When — DELETE /api/tasks/$TASK_ID"
echo "REQUEST_HEADERS: DELETE $BASE_URL/api/tasks/$TASK_ID"
echo "REQUEST_BODY: (none)"
STATUS=$(curl -s -o /dev/null -w '%{http_code}' \
  -b "/tmp/cookies-cascade-$SUFFIX.txt" \
  -X DELETE "$BASE_URL/api/tasks/$TASK_ID")
echo "RESPONSE_HEADERS: HTTP $STATUS"
echo "RESPONSE_BODY: (none — 204)"

# Then — assert task deleted
echo "STEP: Then — assert DELETE returned 204"
[ "$STATUS" = "204" ] || { echo "ASSERTION_FAILED: expected HTTP 204 for delete task, got ${STATUS}"; exit 1; }

# Attempt to fetch comments — should be 404
echo "STEP: Then — GET /api/tasks/$TASK_ID/comments should return 404"
COMMENTS_RESP=$(curl -s -w '\n%{http_code}' \
  -b "/tmp/cookies-cascade-$SUFFIX.txt" \
  "$BASE_URL/api/tasks/$TASK_ID/comments")
COMMENTS_HTTP=$(echo "$COMMENTS_RESP" | tail -1)
COMMENTS_JSON=$(echo "$COMMENTS_RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $COMMENTS_HTTP"
echo "RESPONSE_BODY: $COMMENTS_JSON"
[ "$COMMENTS_HTTP" = "404" ] || { echo "ASSERTION_FAILED: expected HTTP 404 for comments after delete, got ${COMMENTS_HTTP}"; exit 1; }

GOT_ERROR=$(echo "$COMMENTS_JSON" | jq -r '.error')
[ "$GOT_ERROR" = "Task not found" ] || { echo "ASSERTION_FAILED: expected error 'Task not found' from comments endpoint, got '$GOT_ERROR'"; exit 1; }

# Attempt to fetch the task itself — should be 404
echo "STEP: Then — GET /api/tasks/$TASK_ID should return 404"
echo "REQUEST_HEADERS: GET $BASE_URL/api/tasks/$TASK_ID"
echo "REQUEST_BODY: (none)"
STATUS2=$(curl -s -o /dev/null -w '%{http_code}' \
  -b "/tmp/cookies-cascade-$SUFFIX.txt" \
  "$BASE_URL/api/tasks/$TASK_ID")
echo "RESPONSE_HEADERS: HTTP $STATUS2"
echo "RESPONSE_BODY: (suppressed — 404 expected)"
[ "$STATUS2" = "404" ] || { echo "ASSERTION_FAILED: expected HTTP 404 for task after delete, got ${STATUS2}"; exit 1; }

# Cleanup — cookie file only (task already deleted)
rm -f "/tmp/cookies-cascade-$SUFFIX.txt"

echo "CODEVALID_TEST_ASSERTION_OK:cascade_delete_removes_comments"
