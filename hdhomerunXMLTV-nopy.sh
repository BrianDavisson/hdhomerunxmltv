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

printf '\n╔════════════════════════════════════════════════════════════╗\n'
printf '║           HDHomeRun XMLTV URL Generator                    ║\n'
printf '╚════════════════════════════════════════════════════════════╝\n\n'

printf '🔍 Discovering HDHomeRun device at %s...\n' "$DISCOVER_URL"
discover_json="$(curl --fail --silent --show-error --location "$DISCOVER_URL")" ||
  die "could not retrieve $DISCOVER_URL"

printf '✓ Device discovered\n\n'

device_auth="$(printf '%s' "$discover_json" | grep -o '"DeviceAuth":"[^"]*"' | head -1 | cut -d'"' -f4)" ||
  die "could not read DeviceAuth from the discovery response"

if [ -z "$device_auth" ]; then
  die "discovery response does not contain a DeviceAuth value"
fi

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
