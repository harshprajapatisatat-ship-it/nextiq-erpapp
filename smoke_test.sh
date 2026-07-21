#!/usr/bin/env bash
# Smoke-test the exported site against the running bench.
set -uo pipefail

HOST="${1:-nextiq.local}"
BASE="http://127.0.0.1:8002"

req() {
	printf '%-52s ' "$1"
	curl -s -o /dev/null -w 'status=%{http_code} type=%{content_type}\n' \
		-H "Host: $HOST" "$BASE$1"
}

CHUNK=$(curl -s -H "Host: $HOST" "$BASE/" |
	grep -oE '/assets/nextiq/frontend/_next/static/chunks/[A-Za-z0-9_.-]+\.js' | head -1)
CSS=$(curl -s -H "Host: $HOST" "$BASE/" |
	grep -oE '/assets/nextiq/frontend/_next/static/chunks/[A-Za-z0-9_.-]+\.css' | head -1)

echo "--- exported site ---"
req "/"
[ -n "$CHUNK" ] && req "$CHUNK" || echo "no js chunk found in html!"
[ -n "$CSS" ] && req "$CSS" || echo "no css found in html!"
req "/videos/face-voice-demo.mp4"
req "/logos/wabsus.png"

echo "--- frappe must still work ---"
req "/app"
req "/login"
req "/api/method/frappe.ping"

echo "--- cache headers ---"
[ -n "$CHUNK" ] && curl -s -o /dev/null -D - -H "Host: $HOST" "$BASE$CHUNK" |
	grep -i "cache-control" | head -2
