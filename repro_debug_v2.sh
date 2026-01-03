#!/bin/bash
BASE_URL="http://localhost:8000"
EMAIL="testuser_$(date +%s)@example.com"
PASSWORD="TestPassword123!"
USERNAME=$(echo "$EMAIL" | cut -d'@' -f1)

# Capture all output to a file
exec > debug_output_v2.txt 2>&1

echo "--- STARTING TEST V2 ---"

echo "1. Registering user $EMAIL (username: $USERNAME)..."
curl -v -X POST "$BASE_URL/auth/users/" \
  -H "Content-Type: application/json" \
  -d "{\"email\": \"$EMAIL\", \"username\": \"$USERNAME\", \"password\": \"$PASSWORD\", \"re_password\": \"$PASSWORD\"}"

echo -e "\n\n2. Logging in..."
LOGIN_RESPONSE=$(curl -v -X POST "$BASE_URL/auth/jwt/create/" \
  -H "Content-Type: application/json" \
  -d "{\"email\": \"$EMAIL\", \"password\": \"$PASSWORD\"}")

echo "Login Response Body: $LOGIN_RESPONSE"

TOKEN=$(echo "$LOGIN_RESPONSE" | grep -o '"access":"[^"]*' | cut -d'"' -f4)

if [ -z "$TOKEN" ]; then
  echo "FATAL: Could not get token."
  exit 1
fi

echo "Token obtained."

echo -e "\n\n3. Posting Incident..."
curl -v -X POST "$BASE_URL/api/incidents/" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"incident_type\": \"crime\", \"description\": \"Persistent Test\", \"latitude\": 10.0, \"longitude\": 10.0}"

echo -e "\n\n4. Fetching from /incidents/me/ ..."
curl -v -X GET "$BASE_URL/api/incidents/me/" \
  -H "Authorization: Bearer $TOKEN"

echo -e "\n\n5. Fetching from /incidents/ ..."
curl -v -X GET "$BASE_URL/api/incidents/" \
  -H "Authorization: Bearer $TOKEN"

echo -e "\n\n6. Simulate Relogin (get new token)..."
LOGIN_RESPONSE_2=$(curl -v -X POST "$BASE_URL/auth/jwt/create/" \
  -H "Content-Type: application/json" \
  -d "{\"email\": \"$EMAIL\", \"password\": \"$PASSWORD\"}")
TOKEN_2=$(echo "$LOGIN_RESPONSE_2" | grep -o '"access":"[^"]*' | cut -d'"' -f4)

echo -e "\n\n7. Fetching from /incidents/me/ with TOKEN 2..."
curl -v -X GET "$BASE_URL/api/incidents/me/" \
  -H "Authorization: Bearer $TOKEN_2"

echo "--- END TEST ---"
