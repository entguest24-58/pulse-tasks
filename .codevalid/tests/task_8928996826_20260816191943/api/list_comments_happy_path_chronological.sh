#!/usr/bin/env sh
set -eu

# DEVIATION: plan used http://localhost:6713; scripts run inside Docker so BASE_URL defaults to http://app:6713.
BASE_URL="${BASE_URL:-http://app:6713}"

echo "STEP: Given — seed unique identity"
OWNER_EMAIL="list-comments-chrono-$(date +%s)@example.com"
OWNER_PASS="Password123!"
OWNER_NAME="Chrono Owner"

echo "STEP: Given — register owner"
REGISTER=$(curl -s -c /tmp/owner_cookies_chrono.txt -X POST "$BASE_URL/auth/register" \
  -H 'Content-Type: application/json' \
  -d "{\"email\":\"$OWNER_EMAIL\",\"name\":\"$OWNER_NAME\",\"password\":\"$OWNER_PASS\"}")
echo "REQUEST_BODY: email=$OWNER_EMAIL name=$OWNER_NAME"
echo "RESPONSE_BODY: $REGISTER"

echo "STEP: Given — create task"
TASK_BODY=$(printf '{"title":"Chrono Test Task","description":""}')
echo "REQUEST_BODY: $TASK_BODY"
TASK=$(curl -s -b /tmp/owner_cookies_chrono.txt -c /tmp/owner_cookies_chrono.txt \
  -X POST "$BASE_URL/tasks" \
  -H 'Content-Type: application/json' \
  -d "$TASK_BODY")
echo "RESPONSE_BODY: $TASK"
TASK_ID=$(echo "$TASK" | jq -r '.task.id')
[ -n "$TASK_ID" ] && [ "$TASK_ID" != "null" ] || { echo "ASSERTION_FAILED: task creation failed — $TASK"; exit 1; }
echo "Task ID: $TASK_ID"

echo "STEP: Given — add first (older) comment"
CMT1_BODY=$(printf '{"body":"First comment"}')
echo "REQUEST_BODY: $CMT1_BODY"
CMT1=$(curl -s -b /tmp/owner_cookies_chrono.txt \
  -X POST "$BASE_URL/tasks/$TASK_ID/comments" \
  -H 'Content-Type: application/json' \
  -d "$CMT1_BODY")
echo "RESPONSE_BODY: $CMT1"
CMT1_ID=$(echo "$CMT1" | jq -r '.comment.id')
CMT1_CREATEDAT=$(echo "$CMT1" | jq -r '.comment.createdAt')
[ -n "$CMT1_ID" ] && [ "$CMT1_ID" != "null" ] || { echo "ASSERTION_FAILED: first comment creation failed — $CMT1"; exit 1; }
echo "Comment 1 ID: $CMT1_ID createdAt: $CMT1_CREATEDAT"

echo "STEP: Given — wait 1 second for distinct timestamps"
sleep 1

echo "STEP: Given — add second (newer) comment"
CMT2_BODY=$(printf '{"body":"Second comment"}')
echo "REQUEST_BODY: $CMT2_BODY"
CMT2=$(curl -s -b /tmp/owner_cookies_chrono.txt \
  -X POST "$BASE_URL/tasks/$TASK_ID/comments" \
  -H 'Content-Type: application/json' \
  -d "$CMT2_BODY")
echo "RESPONSE_BODY: $CMT2"
CMT2_ID=$(echo "$CMT2" | jq -r '.comment.id')
CMT2_CREATEDAT=$(echo "$CMT2" | jq -r '.comment.createdAt')
[ -n "$CMT2_ID" ] && [ "$CMT2_ID" != "null" ] || { echo "ASSERTION_FAILED: second comment creation failed — $CMT2"; exit 1; }
echo "Comment 2 ID: $CMT2_ID createdAt: $CMT2_CREATEDAT"

echo "STEP: When — GET comments for the task"
echo "REQUEST_HEADERS: Cookie from /tmp/owner_cookies_chrono.txt"
RESPONSE=$(curl -s -w '\n%{http_code}' -b /tmp/owner_cookies_chrono.txt \
  "$BASE_URL/tasks/$TASK_ID/comments")
HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | sed '$d')
echo "RESPONSE_HEADERS: HTTP $HTTP_CODE"
echo "RESPONSE_BODY: $BODY"

echo "STEP: Then — assert HTTP 200"
[ "$HTTP_CODE" = "200" ] || { echo "ASSERTION_FAILED: expected HTTP 200 got ${HTTP_CODE} — $BODY"; exit 1; }

echo "STEP: Then — assert comments array length is 2"
COUNT=$(echo "$BODY" | jq '.comments | length')
[ "$COUNT" = "2" ] || { echo "ASSERTION_FAILED: expected 2 comments got ${COUNT} — $BODY"; exit 1; }

echo "STEP: Then — assert chronological order (oldest first)"
FIRST_ID=$(echo "$BODY" | jq -r '.comments[0].id')
SECOND_ID=$(echo "$BODY" | jq -r '.comments[1].id')
[ "$FIRST_ID" = "$CMT1_ID" ] || { echo "ASSERTION_FAILED: first comment should be $CMT1_ID but got $FIRST_ID"; exit 1; }
[ "$SECOND_ID" = "$CMT2_ID" ] || { echo "ASSERTION_FAILED: second comment should be $CMT2_ID but got $SECOND_ID"; exit 1; }

echo "STEP: Then — assert each comment has body and createdAt"
FIRST_BODY=$(echo "$BODY" | jq -r '.comments[0].body')
FIRST_CAT=$(echo "$BODY" | jq -r '.comments[0].createdAt')
SECOND_BODY=$(echo "$BODY" | jq -r '.comments[1].body')
SECOND_CAT=$(echo "$BODY" | jq -r '.comments[1].createdAt')
[ "$FIRST_BODY" = "First comment" ] || { echo "ASSERTION_FAILED: first body mismatch: $FIRST_BODY"; exit 1; }
[ -n "$FIRST_CAT" ] && [ "$FIRST_CAT" != "null" ] || { echo "ASSERTION_FAILED: first comment missing createdAt"; exit 1; }
[ "$SECOND_BODY" = "Second comment" ] || { echo "ASSERTION_FAILED: second body mismatch: $SECOND_BODY"; exit 1; }
[ -n "$SECOND_CAT" ] && [ "$SECOND_CAT" != "null" ] || { echo "ASSERTION_FAILED: second comment missing createdAt"; exit 1; }

echo "STEP: Cleanup — delete the task (cascades to comments)"
curl -s -b /tmp/owner_cookies_chrono.txt -X DELETE "$BASE_URL/tasks/$TASK_ID" > /dev/null
rm -f /tmp/owner_cookies_chrono.txt

echo "CODEVALID_TEST_ASSERTION_OK:list_comments_happy_path_chronological"
