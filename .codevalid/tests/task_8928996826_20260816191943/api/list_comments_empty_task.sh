#!/usr/bin/env sh
set -eu

# DEVIATION: plan used http://localhost:6713; scripts run inside Docker so BASE_URL defaults to http://app:6713.
BASE_URL="${BASE_URL:-http://app:6713}"

echo "STEP: Given — seed unique identity"
OWNER_EMAIL="list-comments-empty-$(date +%s)@example.com"
OWNER_PASS="Password123!"
OWNER_NAME="Empty Task Owner"

echo "STEP: Given — register owner"
REGISTER=$(curl -s -c /tmp/owner_cookies_empty.txt -X POST "$BASE_URL/auth/register" \
  -H 'Content-Type: application/json' \
  -d "{\"email\":\"$OWNER_EMAIL\",\"name\":\"$OWNER_NAME\",\"password\":\"$OWNER_PASS\"}")
echo "REQUEST_BODY: email=$OWNER_EMAIL name=$OWNER_NAME"
echo "RESPONSE_BODY: $REGISTER"

echo "STEP: Given — create task with no comments"
TASK_BODY=$(printf '{"title":"Empty Comments Task","description":""}')
echo "REQUEST_BODY: $TASK_BODY"
TASK=$(curl -s -b /tmp/owner_cookies_empty.txt -c /tmp/owner_cookies_empty.txt \
  -X POST "$BASE_URL/tasks" \
  -H 'Content-Type: application/json' \
  -d "$TASK_BODY")
echo "RESPONSE_BODY: $TASK"
TASK_ID=$(echo "$TASK" | jq -r '.task.id')
[ -n "$TASK_ID" ] && [ "$TASK_ID" != "null" ] || { echo "ASSERTION_FAILED: task creation failed — $TASK"; exit 1; }
echo "Task ID: $TASK_ID"

echo "STEP: When — GET comments for the task (no comments added)"
echo "REQUEST_HEADERS: Cookie from /tmp/owner_cookies_empty.txt"
RESPONSE=$(curl -s -w '\n%{http_code}' -b /tmp/owner_cookies_empty.txt \
  "$BASE_URL/tasks/$TASK_ID/comments")
HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | sed '$d')
echo "RESPONSE_HEADERS: HTTP $HTTP_CODE"
echo "RESPONSE_BODY: $BODY"

echo "STEP: Then — assert HTTP 200"
[ "$HTTP_CODE" = "200" ] || { echo "ASSERTION_FAILED: expected HTTP 200 got ${HTTP_CODE} — $BODY"; exit 1; }

echo "STEP: Then — assert comments array is empty"
COUNT=$(echo "$BODY" | jq '.comments | length')
[ "$COUNT" = "0" ] || { echo "ASSERTION_FAILED: expected 0 comments got ${COUNT} — $BODY"; exit 1; }
HAS_KEY=$(echo "$BODY" | jq 'has("comments")')
[ "$HAS_KEY" = "true" ] || { echo "ASSERTION_FAILED: response missing comments key"; exit 1; }

echo "STEP: Cleanup — delete the task"
curl -s -b /tmp/owner_cookies_empty.txt -X DELETE "$BASE_URL/tasks/$TASK_ID" > /dev/null
rm -f /tmp/owner_cookies_empty.txt

echo "CODEVALID_TEST_ASSERTION_OK:list_comments_empty_task"
