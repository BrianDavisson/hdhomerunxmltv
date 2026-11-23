#!/usr/bin/env bash

set -euo pipefail

DISCOVER_URL="${HDHOMERUN_DISCOVER_URL:-http://hdhomerun.local/discover.json}"
API_URL="https://api.hdhomerun.com/api/xmltv"

die() {
  printf '❌ Error: %s\n' "$*" >&2
  exit 1
}

command -v curl >/dev/null 2>&1 ||
  die "curl is required but was not found in PATH"

command -v python3 >/dev/null 2>&1 ||
  die "python3 is required but was not found in PATH"

printf '\n╔════════════════════════════════════════════════════════════╗\n'
printf '║           HDHomeRun XMLTV URL Generator                    ║\n'
printf '╚════════════════════════════════════════════════════════════╝\n\n'

printf '🔍 Discovering HDHomeRun device at %s...\n' "$DISCOVER_URL"
discover_json="$(curl --fail --silent --show-error --location "$DISCOVER_URL")" ||
  die "could not retrieve $DISCOVER_URL"

printf '✓ Device discovered\n\n'

device_auth="$(
  printf '%s' "$discover_json" | python3 -c '
import json
import sys

try:
    data = json.load(sys.stdin)
except json.JSONDecodeError as exc:
    raise SystemExit("discovery response is not valid JSON: " + str(exc))

auth = data.get("DeviceAuth")
if not isinstance(auth, str) or not auth:
    raise SystemExit("discovery response does not contain a DeviceAuth value")

print(auth)
'
)" || die "could not read DeviceAuth from the discovery response"

xmltv_url="${API_URL}?DeviceAuth=${device_auth}"

printf '📋 Generated XMLTV URL:\n'
printf '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n'
printf '%s\n' "$xmltv_url"
printf '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n\n'

printf '🧪 Testing XMLTV URL connectivity...\n'
if curl --fail --silent --show-error --location --head "$xmltv_url" >/dev/null 2>&1; then
  printf '\n✅ SUCCESS: XMLTV URL is accessible and returns valid data.\n\n'
  exit 0
else
  printf '\n❌ FAILURE: XMLTV URL is not accessible or did not return valid data.\n\n'
  exit 1
fi
