#Requires -Version 5.0

function Update-HdhomerunHostsFile {
  param(
    [string]$Path,
    [string]$Address,
    [string]$HostName
  )

  $encoding = [System.Text.Encoding]::GetEncoding(28591)
  $contents = $encoding.GetString([System.IO.File]::ReadAllBytes($Path))
  if ($contents.Contains([char]0)) {
    throw "Hosts file contains null bytes; its encoding is not supported."
  }
  $prefix = ''
  $utf8_bom = $encoding.GetString([byte[]](0xEF, 0xBB, 0xBF))
  if ($contents.StartsWith($utf8_bom)) {
    $prefix = $utf8_bom
    $contents = $contents.Substring($utf8_bom.Length)
  }
  $lines = [regex]::Split($contents, '(?<=\n)')
  $found = $false

  for ($i = 0; $i -lt $lines.Length; $i++) {
    $line = $lines[$i]
    $body = $line.TrimEnd("`r", "`n")
    $ending = $line.Substring($body.Length)
    $entry = ($body -split '#', 2)[0].Trim()
    if (-not $entry) { continue }
    $fields = $entry -split '\s+'
    if ($fields.Length -lt 2 -or $fields[1..($fields.Length - 1)] -notcontains $HostName) {
      continue
    }
    if ($found -or $fields.Length -ne 2) {
      throw "Hosts file has duplicate or shared entries for $HostName; resolve them before running the script."
    }
    $found = $true
    $address_match = [regex]::Match($body, '^([ \t]*)\S+')
    $lines[$i] = $address_match.Groups[1].Value + $Address +
      $body.Substring($address_match.Length) + $ending
  }

  $updated = $lines -join ''
  if (-not $found) {
    if ($updated.Length -gt 0 -and -not $updated.EndsWith("`n")) {
      $updated += "`r`n"
    }
    $updated += "$Address`t$HostName`r`n"
  }
  if ($updated -eq $contents) { return }

  $temp = Join-Path ([System.IO.Path]::GetDirectoryName($Path)) (".hosts." + [guid]::NewGuid().ToString("N"))
  try {
    [System.IO.File]::WriteAllBytes($temp, $encoding.GetBytes($prefix + $updated))
    [System.IO.File]::Replace($temp, $Path, [NullString]::Value)
  } finally {
    if (Test-Path -LiteralPath $temp) {
      Remove-Item -LiteralPath $temp -ErrorAction Continue
    }
  }
}

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  Write-Host "Error: Run PowerShell as administrator to update the hosts file." -ForegroundColor Red
  exit 1
}

$target_ip = $env:HDHOMERUN_TARGET_IP
$parsed_ip = $null
if ([string]::IsNullOrWhiteSpace($target_ip) -or
    -not [System.Net.IPAddress]::TryParse($target_ip, [ref]$parsed_ip)) {
  Write-Host "Error: Set HDHOMERUN_TARGET_IP to a valid IP address." -ForegroundColor Red
  exit 1
}
$target_hostname = $env:HDHOMERUN_HOSTNAME
if ([string]::IsNullOrWhiteSpace($target_hostname)) {
  $target_hostname = "hdhomerun.local"
}
if ($target_hostname -notmatch '^[A-Za-z0-9](?:[A-Za-z0-9.-]*[A-Za-z0-9])?$' -or
    [System.Uri]::CheckHostName($target_hostname) -ne [System.UriHostNameType]::Dns) {
  Write-Host "Error: HDHOMERUN_HOSTNAME must be a valid hostname." -ForegroundColor Red
  exit 1
}
$hosts_file = $env:HDHOMERUN_HOSTS_FILE
if ([string]::IsNullOrWhiteSpace($hosts_file)) {
  $hosts_file = Join-Path $env:SystemRoot "System32\drivers\etc\hosts"
}

try {
  $hosts_file = (Resolve-Path -LiteralPath $hosts_file -ErrorAction Stop).ProviderPath
  Update-HdhomerunHostsFile -Path $hosts_file -Address $target_ip -HostName $target_hostname
  Write-Host "Hosts file mapping configured for $target_hostname." -ForegroundColor Green
} catch {
  Write-Host "Error: Could not update hosts file: $($_.Exception.Message)" -ForegroundColor Red
  exit 1
}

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

$output_file = Join-Path $PSScriptRoot "xmltv.xml"
$temp_file = Join-Path $PSScriptRoot (".xmltv.xml." + [guid]::NewGuid().ToString("N"))
Write-Host "Downloading XMLTV guide..." -ForegroundColor Blue

try {
  Invoke-WebRequest -Uri $xmltv_url -OutFile $temp_file -UseBasicParsing -ErrorAction Stop
  if ((Get-Item -LiteralPath $temp_file -ErrorAction Stop).Length -eq 0) {
    throw "Downloaded XMLTV guide is empty"
  }
  if (Test-Path -LiteralPath $output_file) {
    [System.IO.File]::Replace($temp_file, $output_file, [NullString]::Value)
  } else {
    [System.IO.File]::Move($temp_file, $output_file)
  }
  Write-Host ""
  Write-Host "SUCCESS: XMLTV guide saved to $output_file" -ForegroundColor Green
  Write-Host ""
} catch {
  Write-Host ""
  Write-Host "FAILURE: Could not download or save XMLTV guide." -ForegroundColor Red
  Write-Host $_.Exception.Message -ForegroundColor Red
  Write-Host ""
  exit 1
} finally {
  if (Test-Path -LiteralPath $temp_file) {
    Remove-Item -LiteralPath $temp_file -ErrorAction Continue
  }
}
