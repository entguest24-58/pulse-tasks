#!/usr/bin/env sh
set -eu

# DEVIATION: plan says reset DATA_FILE via 'docker compose exec api'; service is named
# 'app' (not 'api') in docker-compose.yml, and the seed-test container has no docker
# socket access under DinD/Kubernetes — no shared volume exists between app and seed-test.
# Using a unique CASE_SUFFIX email per run for test isolation instead of a full DB reset.
# Cleanup uses DELETE /api/tasks/:id (available in routes) rather than file reset.

BASE_URL="${BASE_URL:-http://app:6713}"
CASE_SUFFIX="$(date +%s%N 2>/dev/null || date +%s)"
TEST_EMAIL="happy-create-${CASE_SUFFIX}@test.local"
TEST_NAME="Happy User"
TEST_PASSWORD="Password123!"
TASK_TITLE="Test Task Happy Path"
TASK_DESCRIPTION="Some notes"

# ---------------------------------------------------------------------------
# Given — register a test user and capture auth cookie + user id
# ---------------------------------------------------------------------------
echo "STEP: Given — register test user ${TEST_EMAIL}"

REGISTER_BODY="$(printf '{"email":"%s","name":"%s","password":"%s"}' \
  "$TEST_EMAIL" "$TEST_NAME" "$TEST_PASSWORD")"

echo "REQUEST_BODY: ${REGISTER_BODY}"

REGISTER_RESPONSE="$(curl -s -D - \
  -X POST "${BASE_URL}/api/auth/register" \
  -H 'Content-Type: application/json' \
  -d "$REGISTER_BODY")"

echo "REGISTER_RESPONSE: ${REGISTER_RESPONSE}"

# Split headers from body (headers end at first blank line)
REGISTER_HEADERS="$(printf '%s' "$REGISTER_RESPONSE" | awk 'BEGIN{RS="\r\n"} /^$/{found=1; next} !found{print}')"
REGISTER_HTTP_BODY="$(printf '%s' "$REGISTER_RESPONSE" | awk 'BEGIN{RS="\r\n"} found{print} /^$/{found=1}')"

echo "RESPONSE_HEADERS: ${REGISTER_HEADERS}"
echo "RESPONSE_BODY: ${REGISTER_HTTP_BODY}"

REGISTER_CODE="$(printf '%s' "$REGISTER_HEADERS" | head -1 | awk '{print $2}')"
echo "REGISTER HTTP status: ${REGISTER_CODE}"

[ "$REGISTER_CODE" = "201" ] || { echo "ASSERTION_FAILED: register expected HTTP 201 got ${REGISTER_CODE}"; exit 1; }

# Extract pulse_token cookie from Set-Cookie header
TOKEN="$(printf '%s' "$REGISTER_HEADERS" | grep -i 'set-cookie:' | grep 'pulse_token' | sed 's/.*pulse_token=//;s/;.*//' | tr -d '\r\n')"
[ -n "$TOKEN" ] || { echo "ASSERTION_FAILED: pulse_token cookie not found in register response"; exit 1; }
echo "TOKEN captured: ${TOKEN}"

# Extract user id from register response body
USER_ID="$(printf '%s' "$REGISTER_HTTP_BODY" | jq -r '.user.id // empty')"
[ -n "$USER_ID" ] || { echo "ASSERTION_FAILED: user.id not found in register response body"; exit 1; }
echo "USER_ID: ${USER_ID}"

# ---------------------------------------------------------------------------
# When — POST /api/tasks to create a new task
# ---------------------------------------------------------------------------
echo "STEP: When — POST /api/tasks with title '${TASK_TITLE}'"

TASK_BODY="$(printf '{"title":"%s","description":"%s"}' "$TASK_TITLE" "$TASK_DESCRIPTION")"
echo "REQUEST_BODY: ${TASK_BODY}"
echo "REQUEST_HEADERS: Cookie: pulse_token=${TOKEN}"

CREATE_RESPONSE="$(curl -s -D - \
  -X POST "${BASE_URL}/api/tasks" \
  -H 'Content-Type: application/json' \
  -H "Cookie: pulse_token=${TOKEN}" \
  -d "$TASK_BODY")"

echo "CREATE_RESPONSE: ${CREATE_RESPONSE}"

CREATE_HEADERS="$(printf '%s' "$CREATE_RESPONSE" | awk 'BEGIN{RS="\r\n"} /^$/{found=1; next} !found{print}')"
CREATE_HTTP_BODY="$(printf '%s' "$CREATE_RESPONSE" | awk 'BEGIN{RS="\r\n"} found{print} /^$/{found=1}')"

echo "RESPONSE_HEADERS: ${CREATE_HEADERS}"
echo "RESPONSE_BODY: ${CREATE_HTTP_BODY}"

CREATE_CODE="$(printf '%s' "$CREATE_HEADERS" | head -1 | awk '{print $2}')"
echo "CREATE HTTP status: ${CREATE_CODE}"

# ---------------------------------------------------------------------------
# Then — assert HTTP 201 and all task fields
# ---------------------------------------------------------------------------
echo "STEP: Then — assert HTTP 201 and task fields"

[ "$CREATE_CODE" = "201" ] || { echo "ASSERTION_FAILED: expected HTTP 201 got ${CREATE_CODE}; body: ${CREATE_HTTP_BODY}"; exit 1; }

TASK_ID="$(printf '%s' "$CREATE_HTTP_BODY" | jq -r '.task.id // empty')"
[ -n "$TASK_ID" ] || { echo "ASSERTION_FAILED: task.id is empty or missing"; exit 1; }
echo "TASK_ID: ${TASK_ID}"

GOT_TITLE="$(printf '%s' "$CREATE_HTTP_BODY" | jq -r '.task.title // empty')"
[ "$GOT_TITLE" = "$TASK_TITLE" ] || { echo "ASSERTION_FAILED: task.title expected '${TASK_TITLE}' got '${GOT_TITLE}'"; exit 1; }

GOT_DESC="$(printf '%s' "$CREATE_HTTP_BODY" | jq -r '.task.description // empty')"
[ "$GOT_DESC" = "$TASK_DESCRIPTION" ] || { echo "ASSERTION_FAILED: task.description expected '${TASK_DESCRIPTION}' got '${GOT_DESC}'"; exit 1; }

GOT_STATUS="$(printf '%s' "$CREATE_HTTP_BODY" | jq -r '.task.status // empty')"
[ "$GOT_STATUS" = "todo" ] || { echo "ASSERTION_FAILED: task.status expected 'todo' got '${GOT_STATUS}'"; exit 1; }

GOT_USER_ID="$(printf '%s' "$CREATE_HTTP_BODY" | jq -r '.task.userId // empty')"
[ "$GOT_USER_ID" = "$USER_ID" ] || { echo "ASSERTION_FAILED: task.userId expected '${USER_ID}' got '${GOT_USER_ID}'"; exit 1; }

GOT_CREATED_AT="$(printf '%s' "$CREATE_HTTP_BODY" | jq -r '.task.createdAt // empty')"
[ -n "$GOT_CREATED_AT" ] || { echo "ASSERTION_FAILED: task.createdAt is missing"; exit 1; }
printf '%s' "$GOT_CREATED_AT" | grep -qE '^[0-9]{4}-[0-9]{2}-[0-9]{2}T' || { echo "ASSERTION_FAILED: task.createdAt '${GOT_CREATED_AT}' does not match ISO 8601 pattern"; exit 1; }

GOT_UPDATED_AT="$(printf '%s' "$CREATE_HTTP_BODY" | jq -r '.task.updatedAt // empty')"
[ -n "$GOT_UPDATED_AT" ] || { echo "ASSERTION_FAILED: task.updatedAt is missing"; exit 1; }

echo "All task field assertions passed."

# Verify task appears in GET /api/tasks listing
echo "STEP: Then — GET /api/tasks and confirm task appears in list"
echo "REQUEST_HEADERS: Cookie: pulse_token=${TOKEN}"

LIST_RESPONSE="$(curl -s -D - \
  -X GET "${BASE_URL}/api/tasks" \
  -H "Cookie: pulse_token=${TOKEN}")"

echo "LIST_RESPONSE: ${LIST_RESPONSE}"

LIST_HEADERS="$(printf '%s' "$LIST_RESPONSE" | awk 'BEGIN{RS="\r\n"} /^$/{found=1; next} !found{print}')"
LIST_HTTP_BODY="$(printf '%s' "$LIST_RESPONSE" | awk 'BEGIN{RS="\r\n"} found{print} /^$/{found=1}')"

echo "RESPONSE_HEADERS: ${LIST_HEADERS}"
echo "RESPONSE_BODY: ${LIST_HTTP_BODY}"

LIST_CODE="$(printf '%s' "$LIST_HEADERS" | head -1 | awk '{print $2}')"
echo "GET /api/tasks HTTP status: ${LIST_CODE}"

[ "$LIST_CODE" = "200" ] || { echo "ASSERTION_FAILED: GET /api/tasks expected HTTP 200 got ${LIST_CODE}"; exit 1; }

FOUND_ID="$(printf '%s' "$LIST_HTTP_BODY" | jq -r --arg id "$TASK_ID" '.tasks[] | select(.id == $id) | .id // empty')"
[ "$FOUND_ID" = "$TASK_ID" ] || { echo "ASSERTION_FAILED: task id '${TASK_ID}' not found in GET /api/tasks response"; exit 1; }

FOUND_TITLE="$(printf '%s' "$LIST_HTTP_BODY" | jq -r --arg id "$TASK_ID" '.tasks[] | select(.id == $id) | .title // empty')"
[ "$FOUND_TITLE" = "$TASK_TITLE" ] || { echo "ASSERTION_FAILED: listed task title expected '${TASK_TITLE}' got '${FOUND_TITLE}'"; exit 1; }

FOUND_STATUS="$(printf '%s' "$LIST_HTTP_BODY" | jq -r --arg id "$TASK_ID" '.tasks[] | select(.id == $id) | .status // empty')"
[ "$FOUND_STATUS" = "todo" ] || { echo "ASSERTION_FAILED: listed task status expected 'todo' got '${FOUND_STATUS}'"; exit 1; }

echo "All GET /api/tasks list assertions passed."

# ---------------------------------------------------------------------------
# Cleanup — delete the created task
# ---------------------------------------------------------------------------
echo "STEP: Cleanup — DELETE /api/tasks/${TASK_ID}"
echo "REQUEST_HEADERS: Cookie: pulse_token=${TOKEN}"

DELETE_RESPONSE="$(curl -s -o /dev/null -w '%{http_code}' \
  -X DELETE "${BASE_URL}/api/tasks/${TASK_ID}" \
  -H "Cookie: pulse_token=${TOKEN}")"

echo "DELETE HTTP status: ${DELETE_RESPONSE}"
[ "$DELETE_RESPONSE" = "204" ] || echo "WARNING: cleanup DELETE returned ${DELETE_RESPONSE} (non-fatal)"

echo "CODEVALID_TEST_ASSERTION_OK:create_task_happy_path"
