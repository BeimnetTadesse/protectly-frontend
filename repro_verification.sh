#!/bin/bash
BASE_URL="http://localhost:8000"
EMAIL="testuser_verify_$(date +%s)@example.com"
PASSWORD="TestPassword123!"
USERNAME=$(echo "$EMAIL" | cut -d'@' -f1)

exec > verification_output.txt 2>&1

echo "--- STARTING VERIFICATION TEST ---"

echo "1. Registering user..."
curl -s -X POST "$BASE_URL/auth/users/" -H "Content-Type: application/json" -d "{\"email\": \"$EMAIL\", \"username\": \"$USERNAME\", \"password\": \"$PASSWORD\", \"re_password\": \"$PASSWORD\"}" > /dev/null

echo "2. Logging in..."
LOGIN_RESPONSE=$(curl -s -X POST "$BASE_URL/auth/jwt/create/" -H "Content-Type: application/json" -d "{\"email\": \"$EMAIL\", \"password\": \"$PASSWORD\"}")
TOKEN=$(echo "$LOGIN_RESPONSE" | grep -o '"access":"[^"]*' | cut -d'"' -f4)

if [ -z "$TOKEN" ]; then
    echo "FATAL: Login failed"
    exit 1
fi

echo "3. Get User Profile (Logic Step 1)..."
ME_RESPONSE=$(curl -s -X GET "$BASE_URL/auth/users/me/" -H "Authorization: Bearer $TOKEN")
FETCHED_EMAIL=$(echo "$ME_RESPONSE" | grep -o '"email":"[^"]*' | cut -d'"' -f4)
echo "Fetched Email: $FETCHED_EMAIL"

if [ "$FETCHED_EMAIL" != "$EMAIL" ]; then
    echo "FATAL: Email mismatch! Expected $EMAIL, got $FETCHED_EMAIL"
    exit 1
fi

echo "4. Create Incident..."
curl -s -X POST "$BASE_URL/api/incidents/" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"incident_type\": \"crime\", \"description\": \"Verification Report\", \"latitude\": 10.0, \"longitude\": 10.0, \"is_anonymous\": false}" > /dev/null

echo "5. Fetch ALL Incidents (Logic Step 2)..."
ALL_INCIDENTS=$(curl -s -X GET "$BASE_URL/api/incidents/" -H "Authorization: Bearer $TOKEN")

echo "6. Filter Locally (Logic Step 3)..."
# Simple grep check to see if our report is there with our email
COUNT=$(echo "$ALL_INCIDENTS" | grep -o "\"email\":\"$EMAIL\"" | wc -l)

echo "Found $COUNT reports for $EMAIL in the global list."

if [ "$COUNT" -ge 1 ]; then
    echo "SUCCESS: Verification logic holds. Client can find the user's report in the global list."
else
    echo "FAIL: Could not find user's report in the response."
    echo "Dump: $ALL_INCIDENTS"
    exit 1
fi
