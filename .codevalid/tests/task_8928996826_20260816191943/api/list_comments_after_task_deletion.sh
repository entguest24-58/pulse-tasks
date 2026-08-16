#!/usr/bin/env sh
set -eu

# DEVIATION: plan used http://localhost:6713; scripts run inside Docker so BASE_URL defaults to http://app:6713.
BASE_URL="${BASE_URL:-http://app:6713}"

echo "STEP: Given — seed unique identity"
OWNER_EMAIL="list-comments-cascade-$(date +%s)@example.com"
PASS="Password123!"

echo "STEP: Given — register owner"
echo "REQUEST_BODY: email=$OWNER_EMAIL"
curl -s -c /tmp/owner_cookies_cascade.txt -X POST "$BASE_URL/auth/register" \
  -H 'Content-Type: application/json' \
  -d "{\"email\":\"$OWNER_EMAIL\",\"name\":\"Cascade Owner\",\"password\":\"$PASS\"}" > /dev/null

echo "STEP: Given — create a task"
TASK_BODY=$(printf '{"title":"Cascade Delete Task","description":""}')
echo "REQUEST_BODY: $TASK_BODY"
TASK=$(curl -s -b /tmp/owner_cookies_cascade.txt -c /tmp/owner_cookies_cascade.txt \
  -X POST "$BASE_URL/tasks" \
  -H 'Content-Type: application/json' \
  -d "$TASK_BODY")
echo "RESPONSE_BODY: $TASK"
TASK_ID=$(echo "$TASK" | jq -r '.task.id')
[ -n "$TASK_ID" ] && [ "$TASK_ID" != "null" ] || { echo "ASSERTION_FAILED: task creation failed — $TASK"; exit 1; }
echo "Task ID: $TASK_ID"

echo "STEP: Given — add a comment"
CMT_BODY=$(printf '{"body":"Comment to be deleted"}')
echo "REQUEST_BODY: $CMT_BODY"
CMT=$(curl -s -b /tmp/owner_cookies_cascade.txt \
  -X POST "$BASE_URL/tasks/$TASK_ID/comments" \
  -H 'Content-Type: application/json' \
  -d "$CMT_BODY")
echo "RESPONSE_BODY: $CMT"
CMT_ID=$(echo "$CMT" | jq -r '.comment.id')
[ -n "$CMT_ID" ] && [ "$CMT_ID" != "null" ] || { echo "ASSERTION_FAILED: comment creation failed — $CMT"; exit 1; }
echo "Comment ID: $CMT_ID"

echo "STEP: Given — pre-deletion sanity check: comments are visible"
echo "REQUEST_HEADERS: Cookie from /tmp/owner_cookies_cascade.txt"
PRE=$(curl -s -w '\n%{http_code}' -b /tmp/owner_cookies_cascade.txt \
  "$BASE_URL/tasks/$TASK_ID/comments")
PRE_CODE=$(echo "$PRE" | tail -1)
PRE_BODY=$(echo "$PRE" | sed '$d')
echo "RESPONSE_HEADERS: HTTP $PRE_CODE"
echo "RESPONSE_BODY: $PRE_BODY"
[ "$PRE_CODE" = "200" ] || { echo "ASSERTION_FAILED: pre-deletion expected HTTP 200 got ${PRE_CODE} — $PRE_BODY"; exit 1; }
PRE_COUNT=$(echo "$PRE_BODY" | jq '.comments | length')
[ "$PRE_COUNT" = "1" ] || { echo "ASSERTION_FAILED: expected 1 comment before deletion got ${PRE_COUNT}"; exit 1; }

echo "STEP: When — delete the task"
echo "REQUEST_HEADERS: Cookie from /tmp/owner_cookies_cascade.txt"
DEL_CODE=$(curl -s -o /dev/null -w '%{http_code}' -b /tmp/owner_cookies_cascade.txt \
  -X DELETE "$BASE_URL/tasks/$TASK_ID")
echo "RESPONSE_HEADERS: HTTP $DEL_CODE"
[ "$DEL_CODE" = "204" ] || { echo "ASSERTION_FAILED: task deletion expected HTTP 204 got ${DEL_CODE}"; exit 1; }

echo "STEP: When — attempt GET comments on deleted task"
echo "REQUEST_HEADERS: Cookie from /tmp/owner_cookies_cascade.txt"
RESPONSE=$(curl -s -w '\n%{http_code}' -b /tmp/owner_cookies_cascade.txt \
  "$BASE_URL/tasks/$TASK_ID/comments")
HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | sed '$d')
echo "RESPONSE_HEADERS: HTTP $HTTP_CODE"
echo "RESPONSE_BODY: $BODY"

echo "STEP: Then — assert 404: comments no longer accessible"
[ "$HTTP_CODE" = "404" ] || { echo "ASSERTION_FAILED: expected HTTP 404 after deletion got ${HTTP_CODE} — $BODY"; exit 1; }
ERROR=$(echo "$BODY" | jq -r '.error')
[ "$ERROR" = "Task not found" ] || { echo "ASSERTION_FAILED: expected 'Task not found' got '$ERROR'"; exit 1; }

echo "STEP: Cleanup"
rm -f /tmp/owner_cookies_cascade.txt

echo "CODEVALID_TEST_ASSERTION_OK:list_comments_after_task_deletion"
