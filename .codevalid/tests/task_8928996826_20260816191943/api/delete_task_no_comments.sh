#!/usr/bin/env sh
set -eu

# DEVIATION: plan used paths without /api prefix (e.g. /auth/register, /tasks);
# index.ts mounts the router at /api, so actual paths are /api/auth/register, /api/tasks, etc.

BASE_URL="${BASE_URL:-http://app:6713}"

echo "STEP: Given — register owner and create a task with no comments"
SUFFIX=$(uuidgen | tr '[:upper:]' '[:lower:]' | head -c 8)
NOCOMMENTS_EMAIL="delete-nocomments-${SUFFIX}@test.local"
REGISTER_BODY=$(printf '{"email":"%s","name":"NoComments Owner","password":"Password123"}' "$NOCOMMENTS_EMAIL")
echo "REQUEST_BODY: ${REGISTER_BODY}"
REGISTER_RESP=$(curl -s -w '\nHTTP_STATUS:%{http_code}' \
  -c /tmp/nocomments_owner_${SUFFIX}.jar \
  -X POST "${BASE_URL}/api/auth/register" \
  -H 'Content-Type: application/json' \
  -d "$REGISTER_BODY")
REGISTER_BODY_OUT=$(echo "$REGISTER_RESP" | sed '/HTTP_STATUS:/d')
REGISTER_CODE=$(echo "$REGISTER_RESP" | grep 'HTTP_STATUS:' | cut -d: -f2)
echo "RESPONSE_BODY: ${REGISTER_BODY_OUT}"
echo "RESPONSE_STATUS: ${REGISTER_CODE}"
[ "$REGISTER_CODE" = '201' ] || { echo "ASSERTION_FAILED: register expected 201 got ${REGISTER_CODE}"; exit 1; }
echo "$REGISTER_BODY_OUT" | grep -q '"id"' || { echo 'ASSERTION_FAILED: register response missing id'; exit 1; }

CREATE_TASK_BODY='{"title":"No Comments Task"}'
echo "REQUEST_BODY: ${CREATE_TASK_BODY}"
TASK_RESP=$(curl -s -w '\nHTTP_STATUS:%{http_code}' \
  -b /tmp/nocomments_owner_${SUFFIX}.jar \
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

echo "STEP: When — DELETE the task"
echo "REQUEST_BODY: (none)"
DELETE_RESP=$(curl -s -o /tmp/nocomments_del_resp_${SUFFIX}.json -w '%{http_code}' \
  -b /tmp/nocomments_owner_${SUFFIX}.jar \
  -X DELETE "${BASE_URL}/api/tasks/${TASK_ID}")
DELETE_STATUS="$DELETE_RESP"
echo "RESPONSE_BODY: $(cat /tmp/nocomments_del_resp_${SUFFIX}.json 2>/dev/null || true)"
echo "RESPONSE_STATUS: ${DELETE_STATUS}"

echo "STEP: Then — 204 with no meaningful body"
[ "$DELETE_STATUS" = '204' ] || { echo "ASSERTION_FAILED: expected 204 got ${DELETE_STATUS}"; exit 1; }
BODY=$(cat /tmp/nocomments_del_resp_${SUFFIX}.json 2>/dev/null || true)
[ -z "$BODY" ] || [ "$BODY" = 'null' ] || echo "(note: non-empty 204 body: $BODY)"

echo "STEP: Then — task no longer accessible"
echo "REQUEST_BODY: (none)"
GET_STATUS_RESP=$(curl -s -o /tmp/nocomments_get_resp_${SUFFIX}.json -w '%{http_code}' \
  -b /tmp/nocomments_owner_${SUFFIX}.jar \
  "${BASE_URL}/api/tasks/${TASK_ID}")
GET_STATUS="$GET_STATUS_RESP"
echo "RESPONSE_BODY: $(cat /tmp/nocomments_get_resp_${SUFFIX}.json)"
echo "RESPONSE_STATUS: ${GET_STATUS}"
[ "$GET_STATUS" = '404' ] || { echo "ASSERTION_FAILED: expected 404 after delete got ${GET_STATUS}"; exit 1; }
python3 -c "
import sys,json
d=json.load(open('/tmp/nocomments_get_resp_${SUFFIX}.json'))
assert d['error']=='Task not found', d
" || { echo 'ASSERTION_FAILED: wrong error body after delete'; exit 1; }

echo "STEP: Cleanup"
rm -f /tmp/nocomments_owner_${SUFFIX}.jar \
       /tmp/nocomments_del_resp_${SUFFIX}.json \
       /tmp/nocomments_get_resp_${SUFFIX}.json

echo 'CODEVALID_TEST_ASSERTION_OK:delete_task_no_comments'
