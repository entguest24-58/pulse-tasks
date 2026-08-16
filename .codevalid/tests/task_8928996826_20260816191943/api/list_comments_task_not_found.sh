#!/usr/bin/env sh
set -eu

# DEVIATION: plan used http://localhost:6713; scripts run inside Docker so BASE_URL defaults to http://app:6713.
BASE_URL="${BASE_URL:-http://app:6713}"

echo "STEP: Given — seed unique identity"
USER_EMAIL="list-comments-notfound-$(date +%s)@example.com"
USER_PASS="Password123!"
USER_NAME="NotFound Tester"

echo "STEP: Given — register user"
echo "REQUEST_BODY: email=$USER_EMAIL name=$USER_NAME"
curl -s -c /tmp/user_cookies_notfound.txt -X POST "$BASE_URL/auth/register" \
  -H 'Content-Type: application/json' \
  -d "{\"email\":\"$USER_EMAIL\",\"name\":\"$USER_NAME\",\"password\":\"$USER_PASS\"}" > /dev/null

echo "STEP: When — send GET for non-existent task (use a UUID that cannot exist)"
FAKE_ID="00000000-0000-0000-0000-000000000000"
echo "REQUEST_HEADERS: Cookie from /tmp/user_cookies_notfound.txt"
RESPONSE=$(curl -s -w '\n%{http_code}' -b /tmp/user_cookies_notfound.txt \
  "$BASE_URL/tasks/$FAKE_ID/comments")
HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | sed '$d')
echo "RESPONSE_HEADERS: HTTP $HTTP_CODE"
echo "RESPONSE_BODY: $BODY"

echo "STEP: Then — assert 404 status"
[ "$HTTP_CODE" = "404" ] || { echo "ASSERTION_FAILED: expected HTTP 404 got ${HTTP_CODE} — $BODY"; exit 1; }

echo "STEP: Then — assert error payload"
ERROR=$(echo "$BODY" | jq -r '.error')
[ "$ERROR" = "Task not found" ] || { echo "ASSERTION_FAILED: expected 'Task not found' got '$ERROR'"; exit 1; }

echo "STEP: Cleanup"
rm -f /tmp/user_cookies_notfound.txt

echo "CODEVALID_TEST_ASSERTION_OK:list_comments_task_not_found"
