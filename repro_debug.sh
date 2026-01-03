#!/bin/bash
BASE_URL="http://localhost:8000"
EMAIL="testuser_$(date +%s)@example.com"
PASSWORD="TestPassword123!"

# Capture all output to a file
exec > debug_output.txt 2>&1

echo "--- STARTING TEST ---"

echo "1. Registering user $EMAIL..."
curl -v -X POST "$BASE_URL/auth/users/" \
  -H "Content-Type: application/json" \
  -d "{\"email\": \"$EMAIL\", \"password\": \"$PASSWORD\", \"re_password\": \"$PASSWORD\"}"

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

echo "--- END TEST ---"
