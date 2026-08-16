#!/usr/bin/env sh
set -eu

# DEVIATION: plan used paths without /api prefix (e.g. /auth/register, /tasks);
# index.ts mounts the router at /api, so actual paths are /api/auth/register, /api/tasks, etc.

BASE_URL="${BASE_URL:-http://app:6713}"

echo "STEP: Given — register a user to satisfy requireAuth"
UNIQUE_SUFFIX=$(uuidgen | tr '[:upper:]' '[:lower:]' | head -c 8)
NOEXIST_EMAIL="delete-noexist-${UNIQUE_SUFFIX}@test.local"
REGISTER_BODY=$(printf '{"email":"%s","name":"NoExist User","password":"Password123"}' "$NOEXIST_EMAIL")
echo "REQUEST_BODY: ${REGISTER_BODY}"
REGISTER_RESP=$(curl -s -w '\nHTTP_STATUS:%{http_code}' \
  -c /tmp/noexist_user_${UNIQUE_SUFFIX}.jar \
  -X POST "${BASE_URL}/api/auth/register" \
  -H 'Content-Type: application/json' \
  -d "$REGISTER_BODY")
REGISTER_BODY_OUT=$(echo "$REGISTER_RESP" | sed '/HTTP_STATUS:/d')
REGISTER_CODE=$(echo "$REGISTER_RESP" | grep 'HTTP_STATUS:' | cut -d: -f2)
echo "RESPONSE_BODY: ${REGISTER_BODY_OUT}"
echo "RESPONSE_STATUS: ${REGISTER_CODE}"
[ "$REGISTER_CODE" = '201' ] || { echo "ASSERTION_FAILED: register expected 201 got ${REGISTER_CODE}"; exit 1; }
echo "$REGISTER_BODY_OUT" | grep -q '"id"' || { echo 'ASSERTION_FAILED: register response missing id'; exit 1; }

echo "STEP: When — DELETE a UUID that was never a task"
FAKE_ID=$(uuidgen | tr '[:upper:]' '[:lower:]')
echo "REQUEST_BODY: (none)"
DELETE_RESP=$(curl -s -o /tmp/noexist_resp_${UNIQUE_SUFFIX}.json -w '%{http_code}' \
  -b /tmp/noexist_user_${UNIQUE_SUFFIX}.jar \
  -X DELETE "${BASE_URL}/api/tasks/${FAKE_ID}")
DELETE_STATUS="$DELETE_RESP"
echo "RESPONSE_BODY: $(cat /tmp/noexist_resp_${UNIQUE_SUFFIX}.json)"
echo "RESPONSE_STATUS: ${DELETE_STATUS}"

echo "STEP: Then — 404 and correct error body"
[ "$DELETE_STATUS" = '404' ] || { echo "ASSERTION_FAILED: expected 404 got ${DELETE_STATUS}"; exit 1; }
python3 -c "
import sys,json
d=json.load(open('/tmp/noexist_resp_${UNIQUE_SUFFIX}.json'))
assert d['error']=='Task not found', d
" || { echo 'ASSERTION_FAILED: wrong error body'; exit 1; }

echo "STEP: Cleanup"
rm -f /tmp/noexist_user_${UNIQUE_SUFFIX}.jar /tmp/noexist_resp_${UNIQUE_SUFFIX}.json

echo 'CODEVALID_TEST_ASSERTION_OK:delete_nonexistent_task'
