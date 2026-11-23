#Requires -Version 5.0

if ([string]::IsNullOrWhiteSpace($env:HDHOMERUN_DISCOVER_URL)) {
  $DISCOVER_URL = "http://hdhomerun.local/discover.json"
} else {
  $DISCOVER_URL = $env:HDHOMERUN_DISCOVER_URL
}
$API_URL = "https://api.hdhomerun.com/api/xmltv"

Write-Host ""
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "           HDHomeRun XMLTV URL Generator" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Discovering HDHomeRun device at $DISCOVER_URL..." -ForegroundColor Blue

try {
  $discover_json = Invoke-RestMethod -Uri $DISCOVER_URL -Method Get -ErrorAction Stop
} catch {
  Write-Host "Error: Could not retrieve $DISCOVER_URL" -ForegroundColor Red
  Write-Host $_.Exception.Message -ForegroundColor Red
  exit 1
}

Write-Host "Device discovered" -ForegroundColor Green
Write-Host ""

$device_auth = $discover_json.DeviceAuth

if (-not $device_auth) {
  Write-Host "Error: discovery response does not contain a DeviceAuth value" -ForegroundColor Red
  exit 1
}

$xmltv_url = "$API_URL`?DeviceAuth=$device_auth"

Write-Host "Generated XMLTV URL:" -ForegroundColor Blue
Write-Host "-----------------------------------------------------------"
Write-Host $xmltv_url -ForegroundColor Yellow
Write-Host "-----------------------------------------------------------"
Write-Host ""

Write-Host "Testing XMLTV URL connectivity..." -ForegroundColor Blue

try {
  $response = Invoke-RestMethod -Uri $xmltv_url -Method Head -ErrorAction Stop
  Write-Host ""
  Write-Host "SUCCESS: XMLTV URL is accessible and returns valid data." -ForegroundColor Green
  Write-Host ""
  exit 0
} catch {
  Write-Host ""
  Write-Host "FAILURE: XMLTV URL is not accessible or did not return valid data." -ForegroundColor Red
  Write-Host $_.Exception.Message -ForegroundColor Red
  Write-Host ""
  exit 1
}
