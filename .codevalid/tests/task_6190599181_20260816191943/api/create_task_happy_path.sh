#!/usr/bin/env sh
set -eu

# DEVIATION: plan said 'docker compose exec api' to reset DATA_FILE=/data/test.json;
#   compose service is named 'app' (not 'api'), DATA_FILE is /tmp/codevalid-data/app.json
#   inside the app container with no volume mount, and seed-test has no docker CLI.
#   Using unique CASE_SUFFIX for full isolation instead of a file reset.
#   Cleanup uses DELETE /api/tasks/:id (available in callgraph) rather than file reset.

BASE_URL="${BASE_URL:-http://app:6713}"
CASE_SUFFIX="$(date +%s%N 2>/dev/null || date +%s)"
EMAIL="happy-create-${CASE_SUFFIX}@test.local"
TASK_TITLE="Test Task Happy Path ${CASE_SUFFIX}"

# ---------------------------------------------------------------------------
# Given — register a fresh user so we have an authenticated session
# ---------------------------------------------------------------------------
echo "STEP: Given — register test user ${EMAIL}"

REGISTER_BODY="$(printf '{"email":"%s","name":"Happy User","password":"Password123!"}' "$EMAIL")"
echo "REQUEST_HEADERS: POST ${BASE_URL}/api/auth/register  Content-Type: application/json"
echo "REQUEST_BODY: ${REGISTER_BODY}"

REGISTER_RESPONSE="$(curl -si \
  -X POST "${BASE_URL}/api/auth/register" \
  -H 'Content-Type: application/json' \
  -d "$REGISTER_BODY")"

echo "RESPONSE (register):"
echo "${REGISTER_RESPONSE}"

REGISTER_CODE="$(printf '%s' "$REGISTER_RESPONSE" | grep -m1 '^HTTP/' | awk '{print $2}')"
echo "RESPONSE_STATUS: ${REGISTER_CODE}"

[ "$REGISTER_CODE" = "201" ] || { echo "ASSERTION_FAILED: expected HTTP 201 for register, got ${REGISTER_CODE}"; exit 1; }

# Extract Set-Cookie header value for pulse_token
TOKEN="$(printf '%s' "$REGISTER_RESPONSE" | grep -i '^Set-Cookie:' | grep 'pulse_token=' | head -1 | sed 's/.*pulse_token=\([^;]*\).*/\1/')"
[ -n "$TOKEN" ] || { echo "ASSERTION_FAILED: pulse_token cookie not found in register response"; exit 1; }
echo "STEP: Given — captured pulse_token cookie"

# Extract user id from register response body
REGISTER_BODY_JSON="$(printf '%s' "$REGISTER_RESPONSE" | awk 'BEGIN{body=0} /^\r?$/{body=1; next} body{print}')"
echo "RESPONSE_BODY (register): ${REGISTER_BODY_JSON}"
USER_ID="$(printf '%s' "$REGISTER_BODY_JSON" | jq -r '.user.id // empty')"
[ -n "$USER_ID" ] || { echo "ASSERTION_FAILED: user.id not found in register response body"; exit 1; }
echo "STEP: Given — captured user.id=${USER_ID}"

# ---------------------------------------------------------------------------
# When — POST /api/tasks to create a new task
# ---------------------------------------------------------------------------
echo "STEP: When — POST ${BASE_URL}/api/tasks"

CREATE_BODY="$(printf '{"title":"%s","description":"Some notes"}' "$TASK_TITLE")"
echo "REQUEST_HEADERS: POST ${BASE_URL}/api/tasks  Cookie: pulse_token=<TOKEN>  Content-Type: application/json"
echo "REQUEST_BODY: ${CREATE_BODY}"

CREATE_RESPONSE="$(curl -si \
  -X POST "${BASE_URL}/api/tasks" \
  -H 'Content-Type: application/json' \
  -H "Cookie: pulse_token=${TOKEN}" \
  -d "$CREATE_BODY")"

echo "RESPONSE (create task):"
echo "${CREATE_RESPONSE}"

CREATE_CODE="$(printf '%s' "$CREATE_RESPONSE" | grep -m1 '^HTTP/' | awk '{print $2}')"
echo "RESPONSE_STATUS: ${CREATE_CODE}"

# ---------------------------------------------------------------------------
# Then — assert HTTP 201 and all required fields on the returned task
# ---------------------------------------------------------------------------
echo "STEP: Then — assert HTTP 201 and task fields"

[ "$CREATE_CODE" = "201" ] || { echo "ASSERTION_FAILED: expected HTTP 201 for create task, got ${CREATE_CODE}"; exit 1; }

CREATE_BODY_JSON="$(printf '%s' "$CREATE_RESPONSE" | awk 'BEGIN{body=0} /^\r?$/{body=1; next} body{print}')"
echo "RESPONSE_BODY (create task): ${CREATE_BODY_JSON}"

# Assert task.id is a non-empty string
TASK_ID="$(printf '%s' "$CREATE_BODY_JSON" | jq -r '.task.id // empty')"
[ -n "$TASK_ID" ] || { echo "ASSERTION_FAILED: task.id is missing or empty in create response"; exit 1; }
echo "STEP: Then — task.id=${TASK_ID} (OK)"

# Assert task.title
ACTUAL_TITLE="$(printf '%s' "$CREATE_BODY_JSON" | jq -r '.task.title // empty')"
[ "$ACTUAL_TITLE" = "$TASK_TITLE" ] || { echo "ASSERTION_FAILED: task.title expected '${TASK_TITLE}' got '${ACTUAL_TITLE}'"; exit 1; }
echo "STEP: Then — task.title matches (OK)"

# Assert task.description
ACTUAL_DESC="$(printf '%s' "$CREATE_BODY_JSON" | jq -r '.task.description // empty')"
[ "$ACTUAL_DESC" = "Some notes" ] || { echo "ASSERTION_FAILED: task.description expected 'Some notes' got '${ACTUAL_DESC}'"; exit 1; }
echo "STEP: Then — task.description=Some notes (OK)"

# Assert task.status == "todo"
ACTUAL_STATUS="$(printf '%s' "$CREATE_BODY_JSON" | jq -r '.task.status // empty')"
[ "$ACTUAL_STATUS" = "todo" ] || { echo "ASSERTION_FAILED: task.status expected 'todo' got '${ACTUAL_STATUS}'"; exit 1; }
echo "STEP: Then — task.status=todo (OK)"

# Assert task.userId matches the registered user id
ACTUAL_USER_ID="$(printf '%s' "$CREATE_BODY_JSON" | jq -r '.task.userId // empty')"
[ "$ACTUAL_USER_ID" = "$USER_ID" ] || { echo "ASSERTION_FAILED: task.userId expected '${USER_ID}' got '${ACTUAL_USER_ID}'"; exit 1; }
echo "STEP: Then — task.userId matches registered user (OK)"

# Assert task.createdAt matches ISO 8601 pattern
ACTUAL_CREATED_AT="$(printf '%s' "$CREATE_BODY_JSON" | jq -r '.task.createdAt // empty')"
[ -n "$ACTUAL_CREATED_AT" ] || { echo "ASSERTION_FAILED: task.createdAt is missing"; exit 1; }
printf '%s' "$ACTUAL_CREATED_AT" | grep -qE '^[0-9]{4}-[0-9]{2}-[0-9]{2}T' || { echo "ASSERTION_FAILED: task.createdAt '${ACTUAL_CREATED_AT}' does not match ISO 8601 pattern"; exit 1; }
echo "STEP: Then — task.createdAt=${ACTUAL_CREATED_AT} is ISO 8601 (OK)"

# Assert task.updatedAt is present
ACTUAL_UPDATED_AT="$(printf '%s' "$CREATE_BODY_JSON" | jq -r '.task.updatedAt // empty')"
[ -n "$ACTUAL_UPDATED_AT" ] || { echo "ASSERTION_FAILED: task.updatedAt is missing"; exit 1; }
echo "STEP: Then — task.updatedAt=${ACTUAL_UPDATED_AT} is present (OK)"

# ---------------------------------------------------------------------------
# When — GET /api/tasks and verify created task appears in list
# ---------------------------------------------------------------------------
echo "STEP: When — GET ${BASE_URL}/api/tasks to verify task in list"

echo "REQUEST_HEADERS: GET ${BASE_URL}/api/tasks  Cookie: pulse_token=<TOKEN>"

LIST_RESPONSE="$(curl -si \
  -X GET "${BASE_URL}/api/tasks" \
  -H "Cookie: pulse_token=${TOKEN}")"

echo "RESPONSE (list tasks):"
echo "${LIST_RESPONSE}"

LIST_CODE="$(printf '%s' "$LIST_RESPONSE" | grep -m1 '^HTTP/' | awk '{print $2}')"
echo "RESPONSE_STATUS: ${LIST_CODE}"

# ---------------------------------------------------------------------------
# Then — assert HTTP 200 and task appears in list with correct fields
# ---------------------------------------------------------------------------
echo "STEP: Then — assert HTTP 200 and task in list"

[ "$LIST_CODE" = "200" ] || { echo "ASSERTION_FAILED: expected HTTP 200 for list tasks, got ${LIST_CODE}"; exit 1; }

LIST_BODY_JSON="$(printf '%s' "$LIST_RESPONSE" | awk 'BEGIN{body=0} /^\r?$/{body=1; next} body{print}')"
echo "RESPONSE_BODY (list tasks): ${LIST_BODY_JSON}"

# Assert tasks array contains item with matching id
MATCH_ID="$(printf '%s' "$LIST_BODY_JSON" | jq -r --arg id "$TASK_ID" '.tasks[] | select(.id == $id) | .id // empty' | head -1)"
[ "$MATCH_ID" = "$TASK_ID" ] || { echo "ASSERTION_FAILED: task id '${TASK_ID}' not found in GET /api/tasks response"; exit 1; }
echo "STEP: Then — task id found in list (OK)"

# Assert matching task has correct title
MATCH_TITLE="$(printf '%s' "$LIST_BODY_JSON" | jq -r --arg id "$TASK_ID" '.tasks[] | select(.id == $id) | .title // empty' | head -1)"
[ "$MATCH_TITLE" = "$TASK_TITLE" ] || { echo "ASSERTION_FAILED: listed task.title expected '${TASK_TITLE}' got '${MATCH_TITLE}'"; exit 1; }
echo "STEP: Then — listed task.title matches (OK)"

# Assert matching task has status 'todo'
MATCH_STATUS="$(printf '%s' "$LIST_BODY_JSON" | jq -r --arg id "$TASK_ID" '.tasks[] | select(.id == $id) | .status // empty' | head -1)"
[ "$MATCH_STATUS" = "todo" ] || { echo "ASSERTION_FAILED: listed task.status expected 'todo' got '${MATCH_STATUS}'"; exit 1; }
echo "STEP: Then — listed task.status=todo (OK)"

# ---------------------------------------------------------------------------
# Cleanup — delete the created task via DELETE /api/tasks/:id
# (Plan said reset DATA_FILE via docker exec, but seed-test has no docker CLI
#  and DATA_FILE has no volume mount; using API delete for cleanup instead.)
# ---------------------------------------------------------------------------
echo "STEP: Cleanup — DELETE ${BASE_URL}/api/tasks/${TASK_ID}"

echo "REQUEST_HEADERS: DELETE ${BASE_URL}/api/tasks/${TASK_ID}  Cookie: pulse_token=<TOKEN>"

DELETE_RESPONSE="$(curl -si \
  -X DELETE "${BASE_URL}/api/tasks/${TASK_ID}" \
  -H "Cookie: pulse_token=${TOKEN}")"

echo "RESPONSE (delete task):"
echo "${DELETE_RESPONSE}"

DELETE_CODE="$(printf '%s' "$DELETE_RESPONSE" | grep -m1 '^HTTP/' | awk '{print $2}')"
echo "RESPONSE_STATUS (delete): ${DELETE_CODE}"
[ "$DELETE_CODE" = "204" ] || echo "WARNING: cleanup DELETE returned ${DELETE_CODE} (non-fatal)"

echo "CODEVALID_TEST_ASSERTION_OK:create_task_happy_path"
