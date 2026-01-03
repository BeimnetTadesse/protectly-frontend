#!/bin/bash
BASE_URL="http://localhost:8000"
EMAIL="testuser_$(date +%s)@example.com"
PASSWORD="testpassword123"

echo "1. Registering user $EMAIL..."
REG_RESPONSE=$(curl -s -v -X POST "$BASE_URL/auth/users/" \
  -H "Content-Type: application/json" \
  -d "{\"email\": \"$EMAIL\", \"password\": \"$PASSWORD\", \"re_password\": \"$PASSWORD\"}")

echo "Register Response: $REG_RESPONSE"

echo "2. Logging in to get token 1..."
LOGIN_RESPONSE=$(curl -s -v -X POST "$BASE_URL/auth/jwt/create/" \
  -H "Content-Type: application/json" \
  -d "{\"email\": \"$EMAIL\", \"password\": \"$PASSWORD\"}")

echo "Login Response: $LOGIN_RESPONSE"

TOKEN1=$(echo "$LOGIN_RESPONSE" | grep -o '"access":"[^"]*' | cut -d'"' -f4)

if [ -z "$TOKEN1" ]; then
  echo "Failed to get token 1"
  exit 1
fi
echo "Token 1 obtained: $TOKEN1"

echo "3. Posting an incident with Token 1..."
POST_RESPONSE=$(curl -s -v -X POST "$BASE_URL/api/incidents/" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN1" \
  -d "{\"incident_type\": \"crime\", \"description\": \"Test Incident 1\", \"latitude\": 10.0, \"longitude\": 10.0}")

echo "Post Response: $POST_RESPONSE"

echo "4. Fetching incidents with Token 1..."
RESPONSE1=$(curl -s -X GET "$BASE_URL/api/incidents/me/" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN1")
COUNT1=$(echo "$RESPONSE1" | grep -o "Test Incident 1" | wc -l)
echo "Found $COUNT1 incidents (expected 1)."
echo "Fetch 1 Response: $RESPONSE1"

echo "5. Logging in again to get token 2 (simulate fresh login)..."
LOGIN2_RESPONSE=$(curl -s -X POST "$BASE_URL/auth/jwt/create/" \
  -H "Content-Type: application/json" \
  -d "{\"email\": \"$EMAIL\", \"password\": \"$PASSWORD\"}")
TOKEN2=$(echo "$LOGIN2_RESPONSE" | grep -o '"access":"[^"]*' | cut -d'"' -f4)

echo "6. Fetching incidents with Token 2..."
RESPONSE2=$(curl -s -X GET "$BASE_URL/api/incidents/me/" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN2")
COUNT2=$(echo "$RESPONSE2" | grep -o "Test Incident 1" | wc -l)

echo "Found $COUNT2 incidents with new token."
echo "Fetch 2 Response: $RESPONSE2"

if [ "$COUNT2" -eq "0" ]; then
  echo "FAIL: Incident missing after relogin!"
else
  echo "SUCCESS: Incident persisted."
fi
