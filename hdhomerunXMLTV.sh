#!/usr/bin/env bash

# Script to update /etc/hosts with HDHomeRun device IP and generate XMLTV URL
#TARGET_IP="172.31.1.99"
HOSTNAME="hdhomerun.local"
#HOSTS_FILE="/etc/hosts"

# Ensure the script is run as root
if [[ $EUID -ne 0 ]]; then
   echo "Please run as root (e.g., sudo ./hdhomerunXMLTV.sh)"
   exit 1
fi

# Update the IP if the hostname already exists, otherwise append it
if grep -qE "\s${HOSTNAME}(\s|$)" "$HOSTS_FILE"; then
    sed -i.bak -E "s/^.*[[:space:]]${HOSTNAME}([[:space:]]|$).*/${TARGET_IP}\t${HOSTNAME}/" "$HOSTS_FILE"
    echo "Updated ${HOSTNAME} to ${TARGET_IP}"
else
    echo -e "${TARGET_IP}\t${HOSTNAME}" >> "$HOSTS_FILE"
    echo "Added ${HOSTNAME} -> ${TARGET_IP}"
fi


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

script_dir="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" ||
  die "could not determine the script directory"
output_file="$script_dir/xmltv.xml"
temp_file="$(mktemp "$script_dir/.xmltv.xml.XXXXXX")" ||
  die "could not create a temporary file in $script_dir"
trap 'rm -f -- "$temp_file"' EXIT

printf '⬇ Downloading XMLTV guide...\n'
curl --fail --silent --show-error --location --output "$temp_file" "$xmltv_url" ||
  die "could not download XMLTV guide"
[ -s "$temp_file" ] || die "downloaded XMLTV guide is empty"
chmod +r "$temp_file" || die "could not set XMLTV guide permissions"
mv -f -- "$temp_file" "$output_file" || die "could not replace $output_file"

printf '\n✅ SUCCESS: XMLTV guide saved to %s\n\n' "$output_file"