#!/usr/bin/env sh
set -eu

# NOTE: Per the plan, the expected failure mode is that comment.body equals '  trimmed content  '
# (untrimmed) rather than 'trimmed content'. The assertion below checks for the trimmed value,
# so this test will FAIL if the API does not trim the body — that is the intended behaviour
# per the acceptance criteria and plan step 5.

BASE_URL="${BASE_URL:-http://app:6713}"

SUFFIX=$(date +%s%N 2>/dev/null || echo "$RANDOM$RANDOM")

# Given — register user and create task
echo "STEP: Given — register user and create task"

REGISTER_BODY=$(printf '{"email":"comment-trim-%s@test.com","name":"Trim Tester","password":"Password123!"}' "$SUFFIX")
echo "REQUEST_HEADERS: POST $BASE_URL/api/auth/register Content-Type: application/json"
echo "REQUEST_BODY: $REGISTER_BODY"
REGISTER_RESP=$(curl -s -w '\n%{http_code}' -c "/tmp/cookies-trim-$SUFFIX.txt" \
  -X POST "$BASE_URL/api/auth/register" \
  -H 'Content-Type: application/json' \
  -d "$REGISTER_BODY")
REGISTER_HTTP=$(echo "$REGISTER_RESP" | tail -1)
REGISTER_JSON=$(echo "$REGISTER_RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $REGISTER_HTTP"
echo "RESPONSE_BODY: $REGISTER_JSON"
[ "$REGISTER_HTTP" = "201" ] || { echo "ASSERTION_FAILED: expected HTTP 201 for register, got ${REGISTER_HTTP}"; exit 1; }

TASK_BODY='{"title":"Trim Test Task"}'
echo "REQUEST_HEADERS: POST $BASE_URL/api/tasks Content-Type: application/json"
echo "REQUEST_BODY: $TASK_BODY"
TASK_RESP=$(curl -s -w '\n%{http_code}' \
  -b "/tmp/cookies-trim-$SUFFIX.txt" \
  -c "/tmp/cookies-trim-$SUFFIX.txt" \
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

# When — add comment with surrounding spaces
echo "STEP: When — POST /api/tasks/$TASK_ID/comments with body '  trimmed content  '"
COMMENT_BODY='{"body":"  trimmed content  "}'
echo "REQUEST_HEADERS: POST $BASE_URL/api/tasks/$TASK_ID/comments Content-Type: application/json"
echo "REQUEST_BODY: $COMMENT_BODY"
RESP=$(curl -s -w '\n%{http_code}' \
  -b "/tmp/cookies-trim-$SUFFIX.txt" \
  -X POST "$BASE_URL/api/tasks/$TASK_ID/comments" \
  -H 'Content-Type: application/json' \
  -d "$COMMENT_BODY")
RESP_HTTP=$(echo "$RESP" | tail -1)
RESP_JSON=$(echo "$RESP" | head -n -1)
echo "RESPONSE_HEADERS: HTTP $RESP_HTTP"
echo "RESPONSE_BODY: $RESP_JSON"

# Then — assert 201 and trimmed body
echo "STEP: Then — assert 201 and comment.body equals 'trimmed content'"
[ "$RESP_HTTP" = "201" ] || { echo "ASSERTION_FAILED: expected HTTP 201, got ${RESP_HTTP}"; exit 1; }

GOT_BODY=$(echo "$RESP_JSON" | jq -r '.comment.body')
[ "$GOT_BODY" = "trimmed content" ] || { echo "ASSERTION_FAILED: comment.body expected 'trimmed content' (trimmed) got '$GOT_BODY' — body was not trimmed"; exit 1; }

# Cleanup — delete task
echo "STEP: Cleanup — DELETE /api/tasks/$TASK_ID"
echo "REQUEST_HEADERS: DELETE $BASE_URL/api/tasks/$TASK_ID"
echo "REQUEST_BODY: (none)"
DEL_CODE=$(curl -s -o /dev/null -w '%{http_code}' \
  -b "/tmp/cookies-trim-$SUFFIX.txt" \
  -X DELETE "$BASE_URL/api/tasks/$TASK_ID")
echo "RESPONSE_HEADERS: HTTP $DEL_CODE"
echo "RESPONSE_BODY: (none — 204)"
[ "$DEL_CODE" = "204" ] || { echo "ASSERTION_FAILED: expected HTTP 204 for delete task, got ${DEL_CODE}"; exit 1; }

rm -f "/tmp/cookies-trim-$SUFFIX.txt"

echo "CODEVALID_TEST_ASSERTION_OK:add_comment_body_trimming"
