#!/usr/bin/env sh
set -eu

# DEVIATION: plan used paths without /api prefix (e.g. /auth/register, /tasks);
# index.ts mounts the router at /api, so actual paths are /api/auth/register, /api/tasks, etc.

BASE_URL="${BASE_URL:-http://app:6713}"

echo "STEP: Given — register owner user"
UNIQUE_SUFFIX=$(uuidgen | tr '[:upper:]' '[:lower:]' | head -c 8)
OWNER_EMAIL="delete-cascade-${UNIQUE_SUFFIX}@test.local"
REGISTER_BODY=$(printf '{"email":"%s","name":"Cascade Owner","password":"Password123"}' "$OWNER_EMAIL")
echo "REQUEST_BODY: ${REGISTER_BODY}"
REGISTER_RESP=$(curl -s -w '\nHTTP_STATUS:%{http_code}' -c /tmp/owner_cascade_${UNIQUE_SUFFIX}.jar \
  -X POST "${BASE_URL}/api/auth/register" \
  -H 'Content-Type: application/json' \
  -d "$REGISTER_BODY")
REGISTER_BODY_OUT=$(echo "$REGISTER_RESP" | sed '/HTTP_STATUS:/d')
REGISTER_CODE=$(echo "$REGISTER_RESP" | grep 'HTTP_STATUS:' | cut -d: -f2)
echo "RESPONSE_BODY: ${REGISTER_BODY_OUT}"
echo "RESPONSE_STATUS: ${REGISTER_CODE}"
[ "$REGISTER_CODE" = '201' ] || { echo "ASSERTION_FAILED: register expected 201 got ${REGISTER_CODE}"; exit 1; }
echo "$REGISTER_BODY_OUT" | grep -q '"id"' || { echo 'ASSERTION_FAILED: register response missing id'; exit 1; }

echo "STEP: Given — create task"
CREATE_TASK_BODY='{"title":"Cascade Test Task"}'
echo "REQUEST_BODY: ${CREATE_TASK_BODY}"
TASK_RESP=$(curl -s -w '\nHTTP_STATUS:%{http_code}' \
  -b /tmp/owner_cascade_${UNIQUE_SUFFIX}.jar \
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

echo "STEP: Given — add first comment"
COMMENT1_BODY='{"body":"First comment"}'
echo "REQUEST_BODY: ${COMMENT1_BODY}"
COMMENT1_RESP=$(curl -s -w '\nHTTP_STATUS:%{http_code}' \
  -b /tmp/owner_cascade_${UNIQUE_SUFFIX}.jar \
  -X POST "${BASE_URL}/api/tasks/${TASK_ID}/comments" \
  -H 'Content-Type: application/json' \
  -d "$COMMENT1_BODY")
COMMENT1_BODY_OUT=$(echo "$COMMENT1_RESP" | sed '/HTTP_STATUS:/d')
COMMENT1_CODE=$(echo "$COMMENT1_RESP" | grep 'HTTP_STATUS:' | cut -d: -f2)
echo "RESPONSE_BODY: ${COMMENT1_BODY_OUT}"
echo "RESPONSE_STATUS: ${COMMENT1_CODE}"
[ "$COMMENT1_CODE" = '201' ] || { echo "ASSERTION_FAILED: comment 1 creation expected 201 got ${COMMENT1_CODE}"; exit 1; }
echo "$COMMENT1_BODY_OUT" | grep -q '"id"' || { echo 'ASSERTION_FAILED: comment 1 missing id'; exit 1; }

echo "STEP: Given — add second comment"
COMMENT2_BODY='{"body":"Second comment"}'
echo "REQUEST_BODY: ${COMMENT2_BODY}"
COMMENT2_RESP=$(curl -s -w '\nHTTP_STATUS:%{http_code}' \
  -b /tmp/owner_cascade_${UNIQUE_SUFFIX}.jar \
  -X POST "${BASE_URL}/api/tasks/${TASK_ID}/comments" \
  -H 'Content-Type: application/json' \
  -d "$COMMENT2_BODY")
COMMENT2_BODY_OUT=$(echo "$COMMENT2_RESP" | sed '/HTTP_STATUS:/d')
COMMENT2_CODE=$(echo "$COMMENT2_RESP" | grep 'HTTP_STATUS:' | cut -d: -f2)
echo "RESPONSE_BODY: ${COMMENT2_BODY_OUT}"
echo "RESPONSE_STATUS: ${COMMENT2_CODE}"
[ "$COMMENT2_CODE" = '201' ] || { echo "ASSERTION_FAILED: comment 2 creation expected 201 got ${COMMENT2_CODE}"; exit 1; }
echo "$COMMENT2_BODY_OUT" | grep -q '"id"' || { echo 'ASSERTION_FAILED: comment 2 missing id'; exit 1; }

echo "STEP: Given — pre-condition check: task and 2 comments exist"
GET_BEFORE_RESP=$(curl -s -w '\nHTTP_STATUS:%{http_code}' \
  -b /tmp/owner_cascade_${UNIQUE_SUFFIX}.jar \
  "${BASE_URL}/api/tasks/${TASK_ID}")
GET_BEFORE_BODY=$(echo "$GET_BEFORE_RESP" | sed '/HTTP_STATUS:/d')
GET_BEFORE_CODE=$(echo "$GET_BEFORE_RESP" | grep 'HTTP_STATUS:' | cut -d: -f2)
echo "RESPONSE_BODY: ${GET_BEFORE_BODY}"
echo "RESPONSE_STATUS: ${GET_BEFORE_CODE}"
[ "$GET_BEFORE_CODE" = '200' ] || { echo "ASSERTION_FAILED: pre-check GET expected 200 got ${GET_BEFORE_CODE}"; exit 1; }
CHECK_ID="$TASK_ID"
echo "$GET_BEFORE_BODY" | python3 -c "
import sys,json
d=json.load(sys.stdin)
assert d['task']['id']=='${CHECK_ID}', 'task id mismatch'
assert len(d['comments'])==2, 'expected 2 comments, got '+str(len(d['comments']))
" || { echo 'ASSERTION_FAILED: pre-check failed'; exit 1; }

echo "STEP: When — DELETE the task"
echo "REQUEST_BODY: (none)"
DELETE_RESP=$(curl -s -o /tmp/delete_resp_${UNIQUE_SUFFIX}.json -w '%{http_code}' \
  -b /tmp/owner_cascade_${UNIQUE_SUFFIX}.jar \
  -X DELETE "${BASE_URL}/api/tasks/${TASK_ID}")
DELETE_STATUS="$DELETE_RESP"
echo "RESPONSE_BODY: $(cat /tmp/delete_resp_${UNIQUE_SUFFIX}.json 2>/dev/null || true)"
echo "RESPONSE_STATUS: ${DELETE_STATUS}"

echo "STEP: Then — DELETE returns 204"
[ "$DELETE_STATUS" = '204' ] || { echo "ASSERTION_FAILED: expected 204 got ${DELETE_STATUS}"; exit 1; }

echo "STEP: Then — GET task returns 404"
echo "REQUEST_BODY: (none)"
GET_AFTER_RESP=$(curl -s -o /tmp/get_task_resp_${UNIQUE_SUFFIX}.json -w '%{http_code}' \
  -b /tmp/owner_cascade_${UNIQUE_SUFFIX}.jar \
  "${BASE_URL}/api/tasks/${TASK_ID}")
GET_AFTER_STATUS="$GET_AFTER_RESP"
echo "RESPONSE_BODY: $(cat /tmp/get_task_resp_${UNIQUE_SUFFIX}.json)"
echo "RESPONSE_STATUS: ${GET_AFTER_STATUS}"
[ "$GET_AFTER_STATUS" = '404' ] || { echo "ASSERTION_FAILED: expected 404 on GET task got ${GET_AFTER_STATUS}"; exit 1; }
python3 -c "
import sys,json
d=json.load(open('/tmp/get_task_resp_${UNIQUE_SUFFIX}.json'))
assert d['error']=='Task not found', d
" || { echo 'ASSERTION_FAILED: wrong error body on GET task'; exit 1; }

echo "STEP: Then — GET comments returns 404"
echo "REQUEST_BODY: (none)"
COMMENTS_AFTER_RESP=$(curl -s -o /tmp/get_comments_resp_${UNIQUE_SUFFIX}.json -w '%{http_code}' \
  -b /tmp/owner_cascade_${UNIQUE_SUFFIX}.jar \
  "${BASE_URL}/api/tasks/${TASK_ID}/comments")
COMMENTS_AFTER_STATUS="$COMMENTS_AFTER_RESP"
echo "RESPONSE_BODY: $(cat /tmp/get_comments_resp_${UNIQUE_SUFFIX}.json)"
echo "RESPONSE_STATUS: ${COMMENTS_AFTER_STATUS}"
[ "$COMMENTS_AFTER_STATUS" = '404' ] || { echo "ASSERTION_FAILED: expected 404 on GET comments got ${COMMENTS_AFTER_STATUS}"; exit 1; }
python3 -c "
import sys,json
d=json.load(open('/tmp/get_comments_resp_${UNIQUE_SUFFIX}.json'))
assert d['error']=='Task not found', d
" || { echo 'ASSERTION_FAILED: wrong error body on GET comments'; exit 1; }

echo "STEP: Then — task absent from task list"
echo "REQUEST_BODY: (none)"
TASK_LIST_RESP=$(curl -s -w '\nHTTP_STATUS:%{http_code}' \
  -b /tmp/owner_cascade_${UNIQUE_SUFFIX}.jar \
  "${BASE_URL}/api/tasks")
TASK_LIST_BODY=$(echo "$TASK_LIST_RESP" | sed '/HTTP_STATUS:/d')
TASK_LIST_CODE=$(echo "$TASK_LIST_RESP" | grep 'HTTP_STATUS:' | cut -d: -f2)
echo "RESPONSE_BODY: ${TASK_LIST_BODY}"
echo "RESPONSE_STATUS: ${TASK_LIST_CODE}"
CHECK_TASK_ID="$TASK_ID"
echo "$TASK_LIST_BODY" | python3 -c "
import sys,json
tasks=json.load(sys.stdin)['tasks']
assert all(t['id']!='${CHECK_TASK_ID}' for t in tasks), 'deleted task still in list'
" || { echo 'ASSERTION_FAILED: deleted task still in list'; exit 1; }

echo "STEP: Cleanup — remove temp files"
rm -f /tmp/owner_cascade_${UNIQUE_SUFFIX}.jar \
       /tmp/delete_resp_${UNIQUE_SUFFIX}.json \
       /tmp/get_task_resp_${UNIQUE_SUFFIX}.json \
       /tmp/get_comments_resp_${UNIQUE_SUFFIX}.json

echo 'CODEVALID_TEST_ASSERTION_OK:delete_task_cascades_comments'
