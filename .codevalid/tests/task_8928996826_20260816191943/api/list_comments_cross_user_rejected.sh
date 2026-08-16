#!/usr/bin/env sh
set -eu

# DEVIATION: plan used http://localhost:6713; scripts run inside Docker so BASE_URL defaults to http://app:6713.
BASE_URL="${BASE_URL:-http://app:6713}"

echo "STEP: Given — seed unique identities"
TS=$(date +%s)
OWNER_EMAIL="list-comments-owner-${TS}@example.com"
INTRUDER_EMAIL="list-comments-intruder-${TS}@example.com"
PASS="Password123!"

echo "STEP: Given — register owner and capture cookie"
echo "REQUEST_BODY: email=$OWNER_EMAIL"
curl -s -c /tmp/owner_cookies_cross.txt -X POST "$BASE_URL/auth/register" \
  -H 'Content-Type: application/json' \
  -d "{\"email\":\"$OWNER_EMAIL\",\"name\":\"Cross Owner\",\"password\":\"$PASS\"}" > /dev/null

echo "STEP: Given — create a task as owner"
TASK_BODY=$(printf '{"title":"Owner Private Task","description":""}')
echo "REQUEST_BODY: $TASK_BODY"
TASK=$(curl -s -b /tmp/owner_cookies_cross.txt -c /tmp/owner_cookies_cross.txt \
  -X POST "$BASE_URL/tasks" \
  -H 'Content-Type: application/json' \
  -d "$TASK_BODY")
echo "RESPONSE_BODY: $TASK"
TASK_ID=$(echo "$TASK" | jq -r '.task.id')
[ -n "$TASK_ID" ] && [ "$TASK_ID" != "null" ] || { echo "ASSERTION_FAILED: owner task creation failed — $TASK"; exit 1; }
echo "Owner Task ID: $TASK_ID"

echo "STEP: Given — add a comment as owner"
CMT_BODY=$(printf '{"body":"Owner private comment"}')
echo "REQUEST_BODY: $CMT_BODY"
curl -s -b /tmp/owner_cookies_cross.txt \
  -X POST "$BASE_URL/tasks/$TASK_ID/comments" \
  -H 'Content-Type: application/json' \
  -d "$CMT_BODY" > /dev/null

echo "STEP: Given — register intruder"
echo "REQUEST_BODY: email=$INTRUDER_EMAIL"
curl -s -c /tmp/intruder_cookies_cross.txt -X POST "$BASE_URL/auth/register" \
  -H 'Content-Type: application/json' \
  -d "{\"email\":\"$INTRUDER_EMAIL\",\"name\":\"Intruder\",\"password\":\"$PASS\"}" > /dev/null

echo "STEP: When — intruder attempts to GET comments for owner's task"
echo "REQUEST_HEADERS: Cookie from /tmp/intruder_cookies_cross.txt"
RESPONSE=$(curl -s -w '\n%{http_code}' -b /tmp/intruder_cookies_cross.txt \
  "$BASE_URL/tasks/$TASK_ID/comments")
HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | sed '$d')
echo "RESPONSE_HEADERS: HTTP $HTTP_CODE"
echo "RESPONSE_BODY: $BODY"

echo "STEP: Then — assert 404 status (ownership guard, task not found for intruder)"
[ "$HTTP_CODE" = "404" ] || { echo "ASSERTION_FAILED: expected HTTP 404 got ${HTTP_CODE} — $BODY"; exit 1; }

echo "STEP: Then — assert error payload does not reveal comments"
ERROR=$(echo "$BODY" | jq -r '.error')
[ "$ERROR" = "Task not found" ] || { echo "ASSERTION_FAILED: expected 'Task not found' got '$ERROR'"; exit 1; }
HAS_COMMENTS=$(echo "$BODY" | jq 'has("comments")')
[ "$HAS_COMMENTS" = "false" ] || { echo "ASSERTION_FAILED: response should not contain comments field"; exit 1; }

echo "STEP: Cleanup"
curl -s -b /tmp/owner_cookies_cross.txt -X DELETE "$BASE_URL/tasks/$TASK_ID" > /dev/null
rm -f /tmp/owner_cookies_cross.txt /tmp/intruder_cookies_cross.txt

echo "CODEVALID_TEST_ASSERTION_OK:list_comments_cross_user_rejected"
