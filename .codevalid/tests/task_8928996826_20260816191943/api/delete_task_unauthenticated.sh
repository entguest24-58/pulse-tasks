#!/usr/bin/env sh
set -eu

# DEVIATION: plan used paths without /api prefix (e.g. /auth/register, /tasks);
# index.ts mounts the router at /api, so actual paths are /api/auth/register, /api/tasks, etc.

BASE_URL="${BASE_URL:-http://app:6713}"

echo "STEP: Given — register user and create a task to have a real id"
SUFFIX=$(uuidgen | tr '[:upper:]' '[:lower:]' | head -c 8)
UNAUTH_EMAIL="delete-unauth-${SUFFIX}@test.local"
REGISTER_BODY=$(printf '{"email":"%s","name":"Unauth Owner","password":"Password123"}' "$UNAUTH_EMAIL")
echo "REQUEST_BODY: ${REGISTER_BODY}"
REGISTER_RESP=$(curl -s -w '\nHTTP_STATUS:%{http_code}' \
  -c /tmp/unauth_owner_${SUFFIX}.jar \
  -X POST "${BASE_URL}/api/auth/register" \
  -H 'Content-Type: application/json' \
  -d "$REGISTER_BODY")
REGISTER_BODY_OUT=$(echo "$REGISTER_RESP" | sed '/HTTP_STATUS:/d')
REGISTER_CODE=$(echo "$REGISTER_RESP" | grep 'HTTP_STATUS:' | cut -d: -f2)
echo "RESPONSE_BODY: ${REGISTER_BODY_OUT}"
echo "RESPONSE_STATUS: ${REGISTER_CODE}"
[ "$REGISTER_CODE" = '201' ] || { echo "ASSERTION_FAILED: register expected 201 got ${REGISTER_CODE}"; exit 1; }
echo "$REGISTER_BODY_OUT" | grep -q '"id"' || { echo 'ASSERTION_FAILED: register response missing id'; exit 1; }

CREATE_TASK_BODY='{"title":"Unauth Test Task"}'
echo "REQUEST_BODY: ${CREATE_TASK_BODY}"
TASK_RESP=$(curl -s -w '\nHTTP_STATUS:%{http_code}' \
  -b /tmp/unauth_owner_${SUFFIX}.jar \
  -X POST "${BASE_URL}/api/tasks" \
  -H 'Content-Type: application/json' \
  -d "$CREATE_TASK_BODY")
TASK_BODY_OUT=$(echo "$TASK_RESP" | sed '/HTTP_STATUS:/d')
TASK_CODE=$(echo "$TASK_RESP" | grep 'HTTP_STATUS:' | cut -d: -f2)
echo "RESPONSE_BODY: ${TASK_BODY_OUT}"
echo "RESPONSE_STATUS: ${TASK_CODE}"
[ "$TASK_CODE" = '201' ] || { echo "ASSERTION_FAILED: create task expected 201 got ${TASK_CODE}"; exit 1; }
TASK_ID=$(echo "$TASK_BODY_OUT" | python3 -c "import sys,json; print(json.load(sys.stdin)['task']['id'])")
[ -n "$TASK_ID" ] || { echo 'ASSERTION_FAILED: task creation failed'; exit 1; }
echo "TASK_ID: ${TASK_ID}"

echo "STEP: When — DELETE without any auth cookie"
echo "REQUEST_BODY: (none)"
UNAUTH_RESP=$(curl -s -o /tmp/unauth_resp_${SUFFIX}.json -w '%{http_code}' \
  -X DELETE "${BASE_URL}/api/tasks/${TASK_ID}")
UNAUTH_STATUS="$UNAUTH_RESP"
echo "RESPONSE_BODY: $(cat /tmp/unauth_resp_${SUFFIX}.json)"
echo "RESPONSE_STATUS: ${UNAUTH_STATUS}"

echo "STEP: Then — 401 and correct error body"
[ "$UNAUTH_STATUS" = '401' ] || { echo "ASSERTION_FAILED: expected 401 got ${UNAUTH_STATUS}"; exit 1; }
python3 -c "
import sys,json
d=json.load(open('/tmp/unauth_resp_${SUFFIX}.json'))
assert d['error']=='Authentication required', d
" || { echo 'ASSERTION_FAILED: wrong error body'; exit 1; }

echo "STEP: Cleanup — delete task as owner"
echo "REQUEST_BODY: (none)"
CLEANUP_STATUS=$(curl -s -o /dev/null -w '%{http_code}' \
  -b /tmp/unauth_owner_${SUFFIX}.jar \
  -X DELETE "${BASE_URL}/api/tasks/${TASK_ID}")
echo "RESPONSE_STATUS: ${CLEANUP_STATUS}"
rm -f /tmp/unauth_owner_${SUFFIX}.jar /tmp/unauth_resp_${SUFFIX}.json

echo 'CODEVALID_TEST_ASSERTION_OK:delete_task_unauthenticated'
