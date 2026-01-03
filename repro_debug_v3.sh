#!/bin/bash
BASE_URL="http://localhost:8000"
EMAIL="testuser_$(date +%s)@example.com"
PASSWORD="TestPassword123!"
USERNAME=$(echo "$EMAIL" | cut -d'@' -f1)

exec > debug_output_v3.txt 2>&1

echo "--- STARTING TEST V3 ---"
echo "Registering..."
curl -s -X POST "$BASE_URL/auth/users/" -H "Content-Type: application/json" -d "{\"email\": \"$EMAIL\", \"username\": \"$USERNAME\", \"password\": \"$PASSWORD\", \"re_password\": \"$PASSWORD\"}" > /dev/null

echo "Logging in..."
LOGIN_RESPONSE=$(curl -s -X POST "$BASE_URL/auth/jwt/create/" -H "Content-Type: application/json" -d "{\"email\": \"$EMAIL\", \"password\": \"$PASSWORD\"}")
TOKEN=$(echo "$LOGIN_RESPONSE" | grep -o '"access":"[^"]*' | cut -d'"' -f4)
USER_ID=$(echo "$LOGIN_RESPONSE" | grep -o '"user_id":"[^"]*' | cut -d'"' -f4)  # Make sure this works? 
# Wait, the login response body logged previously didn't show "user_id" in the JSON body, I interpolated it from the token payload "user_id". 
# The actual login response was just refresh/access tokens.
# I need to decode the token to get the user ID, or rely on email.

echo "Token: $TOKEN"

echo -e "\n\n1. Posting Incident (Authenticated, is_anonymous=false)..."
# Explicitly set is_anonymous=false
curl -v -X POST "$BASE_URL/api/incidents/" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"incident_type\": \"crime\", \"description\": \"My Auth Report\", \"latitude\": 10.0, \"longitude\": 10.0, \"is_anonymous\": false}"

echo -e "\n\n2. Fetching /incidents/?email=$EMAIL ..."
curl -v -X GET "$BASE_URL/api/incidents/?email=$EMAIL" \
  -H "Authorization: Bearer $TOKEN"

echo -e "\n\n3. Fetching /incidents/?search=$EMAIL ..."
curl -v -X GET "$BASE_URL/api/incidents/?search=$EMAIL" \
  -H "Authorization: Bearer $TOKEN"

# Decoding token to get ID is hard in bash without dependencies, skipped for now. 
# Will rely on output inspection to see if ID filtering is possible.

echo "--- END TEST ---"
