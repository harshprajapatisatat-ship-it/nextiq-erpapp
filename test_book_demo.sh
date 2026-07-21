#!/usr/bin/env bash
# Exercise the book_demo endpoint exactly as the browser form does.
set -uo pipefail

HOST="${1:-nextiq.local}"
BASE="http://127.0.0.1:8002"
EMAIL="claude-smoketest@example.com"

post() {
	curl -s -X POST "$BASE/api/method/nextiq.api.book_demo" \
		-H "Host: $HOST" \
		-H "Content-Type: application/json" \
		-d "$1"
}

echo "--- 1. valid submission (creates Lead) ---"
post "{\"fullName\":\"Smoke Test\",\"company\":\"Acme\",\"email\":\"$EMAIL\",\"phone\":\"+91 99999 99999\",\"message\":\"hello from the smoke test\"}"
echo

echo "--- 2. same email again (should reuse, not duplicate) ---"
post "{\"fullName\":\"Smoke Test\",\"company\":\"Acme\",\"email\":\"$EMAIL\",\"phone\":\"\",\"message\":\"\"}"
echo

echo "--- 3. missing email (should error) ---"
post '{"fullName":"No Email","company":"Acme","email":"","phone":"","message":""}' |
	grep -oE '"exc_type":"[^"]*"|Email is required' | head -2
echo

echo "--- 4. malformed email (should error) ---"
post '{"fullName":"Bad","company":"Acme","email":"not-an-email","phone":"","message":""}' |
	grep -oE '"exc_type":"[^"]*"' | head -1
echo
