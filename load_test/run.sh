#!/bin/bash
set -e

BASE_URL="${BASE_URL:-http://localhost:3000}"
USER_COUNT="${USER_COUNT:-50}"

echo "=== BrainBolt Load Test ==="
echo "Target: $BASE_URL"
echo "Test users: $USER_COUNT"
echo ""

# Check k6 is installed
if ! command -v k6 &> /dev/null; then
  echo "Error: k6 is not installed."
  echo "Install with: brew install k6"
  exit 1
fi

# Check app is reachable
echo "Checking app health..."
if ! curl -sf "$BASE_URL/up" > /dev/null 2>&1; then
  echo "Error: App not reachable at $BASE_URL/up"
  echo "Start the app first: bin/rails server  (or: docker compose up)"
  exit 1
fi
echo "App is healthy."
echo ""

# Seed test users
echo "Seeding $USER_COUNT test users..."
if [ "$BASE_URL" = "http://localhost:3000" ]; then
  cd "$(dirname "$0")/.."
  bin/rails load_test:seed_users COUNT=$USER_COUNT 2>/dev/null
else
  echo "(Skipping seed — assumes users exist on remote target)"
fi
echo ""

# Run k6
echo "Starting k6 load test..."
echo "────────────────────────────────────────"
k6 run \
  --env BASE_URL="$BASE_URL" \
  --env USER_COUNT="$USER_COUNT" \
  "$(dirname "$0")/k6_quiz.js"

echo ""
echo "────────────────────────────────────────"
echo "Load test complete."
echo ""
echo "To clean up test users: bin/rails load_test:cleanup"
