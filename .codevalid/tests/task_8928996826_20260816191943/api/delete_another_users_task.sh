#!/usr/bin/env sh
set -eu

# DEVIATION: plan used paths without /api prefix (e.g. /auth/register, /tasks);
# index.ts mounts the router at /api, so actual paths are /api/auth/register, /api/tasks, etc.

BASE_URL="${BASE_URL:-http://app:6713}"

echo "STEP: Given — register user A (task owner)"
SUFFIX=$(uuidgen | tr '[:upper:]' '[:lower:]' | head -c 8)
USER_A_EMAIL="delete-owner-a-${SUFFIX}@test.local"
REGISTER_A_BODY=$(printf '{"email":"%s","name":"Owner A","password":"Password123"}' "$USER_A_EMAIL")
echo "REQUEST_BODY: ${REGISTER_A_BODY}"
REGISTER_A_RESP=$(curl -s -w '\nHTTP_STATUS:%{http_code}' \
  -c /tmp/user_a_${SUFFIX}.jar \
  -X POST "${BASE_URL}/api/auth/register" \
  -H 'Content-Type: application/json' \
  -d "$REGISTER_A_BODY")
REGISTER_A_BODY_OUT=$(echo "$REGISTER_A_RESP" | sed '/HTTP_STATUS:/d')
REGISTER_A_CODE=$(echo "$REGISTER_A_RESP" | grep 'HTTP_STATUS:' | cut -d: -f2)
echo "RESPONSE_BODY: ${REGISTER_A_BODY_OUT}"
echo "RESPONSE_STATUS: ${REGISTER_A_CODE}"
[ "$REGISTER_A_CODE" = '201' ] || { echo "ASSERTION_FAILED: register user A expected 201 got ${REGISTER_A_CODE}"; exit 1; }
echo "$REGISTER_A_BODY_OUT" | grep -q '"id"' || { echo 'ASSERTION_FAILED: register user A missing id'; exit 1; }

echo "STEP: Given — create task as user A"
CREATE_TASK_BODY='{"title":"Owner A Task"}'
echo "REQUEST_BODY: ${CREATE_TASK_BODY}"
TASK_RESP=$(curl -s -w '\nHTTP_STATUS:%{http_code}' \
  -b /tmp/user_a_${SUFFIX}.jar \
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

echo "STEP: Given — register user B (non-owner)"
USER_B_EMAIL="delete-nonowner-b-${SUFFIX}@test.local"
REGISTER_B_BODY=$(printf '{"email":"%s","name":"Non-Owner B","password":"Password123"}' "$USER_B_EMAIL")
echo "REQUEST_BODY: ${REGISTER_B_BODY}"
REGISTER_B_RESP=$(curl -s -w '\nHTTP_STATUS:%{http_code}' \
  -c /tmp/user_b_${SUFFIX}.jar \
  -X POST "${BASE_URL}/api/auth/register" \
  -H 'Content-Type: application/json' \
  -d "$REGISTER_B_BODY")
REGISTER_B_BODY_OUT=$(echo "$REGISTER_B_RESP" | sed '/HTTP_STATUS:/d')
REGISTER_B_CODE=$(echo "$REGISTER_B_RESP" | grep 'HTTP_STATUS:' | cut -d: -f2)
echo "RESPONSE_BODY: ${REGISTER_B_BODY_OUT}"
echo "RESPONSE_STATUS: ${REGISTER_B_CODE}"
[ "$REGISTER_B_CODE" = '201' ] || { echo "ASSERTION_FAILED: register user B expected 201 got ${REGISTER_B_CODE}"; exit 1; }
echo "$REGISTER_B_BODY_OUT" | grep -q '"id"' || { echo 'ASSERTION_FAILED: register user B missing id'; exit 1; }

echo "STEP: When — user B attempts DELETE on user A's task"
echo "REQUEST_BODY: (none)"
CROSS_RESP=$(curl -s -o /tmp/cross_resp_${SUFFIX}.json -w '%{http_code}' \
  -b /tmp/user_b_${SUFFIX}.jar \
  -X DELETE "${BASE_URL}/api/tasks/${TASK_ID}")
CROSS_STATUS="$CROSS_RESP"
echo "RESPONSE_BODY: $(cat /tmp/cross_resp_${SUFFIX}.json)"
echo "RESPONSE_STATUS: ${CROSS_STATUS}"

echo "STEP: Then — 404 and correct error body"
[ "$CROSS_STATUS" = '404' ] || { echo "ASSERTION_FAILED: expected 404 got ${CROSS_STATUS}"; exit 1; }
python3 -c "
import sys,json
d=json.load(open('/tmp/cross_resp_${SUFFIX}.json'))
assert d['error']=='Task not found', d
" || { echo 'ASSERTION_FAILED: wrong error body'; exit 1; }

echo "STEP: Then — task still accessible to user A"
echo "REQUEST_BODY: (none)"
OWNER_GET_RESP=$(curl -s -o /tmp/owner_get_resp_${SUFFIX}.json -w '%{http_code}' \
  -b /tmp/user_a_${SUFFIX}.jar \
  "${BASE_URL}/api/tasks/${TASK_ID}")
OWNER_GET_STATUS="$OWNER_GET_RESP"
echo "RESPONSE_BODY: $(cat /tmp/owner_get_resp_${SUFFIX}.json)"
echo "RESPONSE_STATUS: ${OWNER_GET_STATUS}"
[ "$OWNER_GET_STATUS" = '200' ] || { echo "ASSERTION_FAILED: task should still be accessible to owner, got ${OWNER_GET_STATUS}"; exit 1; }
CHECK_TASK_ID="$TASK_ID"
python3 -c "
import sys,json
d=json.load(open('/tmp/owner_get_resp_${SUFFIX}.json'))
assert d['task']['id']=='${CHECK_TASK_ID}', d
" || { echo 'ASSERTION_FAILED: task id mismatch'; exit 1; }

echo "STEP: Cleanup — delete task as owner"
echo "REQUEST_BODY: (none)"
CLEANUP_STATUS=$(curl -s -o /dev/null -w '%{http_code}' \
  -b /tmp/user_a_${SUFFIX}.jar \
  -X DELETE "${BASE_URL}/api/tasks/${TASK_ID}")
echo "RESPONSE_STATUS: ${CLEANUP_STATUS}"
rm -f /tmp/user_a_${SUFFIX}.jar /tmp/user_b_${SUFFIX}.jar \
       /tmp/cross_resp_${SUFFIX}.json /tmp/owner_get_resp_${SUFFIX}.json

echo 'CODEVALID_TEST_ASSERTION_OK:delete_another_users_task'
