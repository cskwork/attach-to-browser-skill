<#
.SYNOPSIS
  Bring up (or reuse) a Chrome/Edge remote-debugging endpoint on a usable port,
  then print its webSocketDebuggerUrl. Windows counterpart of launch-debug-chrome.sh.

.DESCRIPTION
  Chrome allows ONE instance per --user-data-dir. Relaunching over a live debug
  profile silently ignores a new --remote-debugging-port, and a port held by a
  foreign process makes the launch fail quietly. This resolves the port
  deterministically: REUSE if our profile is already serving CDP, else bind a
  verified-free port (scanning upward for the auto case). A pinned -Port is never
  moved silently — if it is taken by a non-CDP process, the script errors out.

.EXAMPLE
  pwsh launch-debug-chrome.ps1                 # auto port from 9333, default profile
.EXAMPLE
  pwsh launch-debug-chrome.ps1 -Port 9500      # pin 9500 (error if foreign-held)
.EXAMPLE
  pwsh launch-debug-chrome.ps1 -Session work   # also attach a playwright-cli session
.EXAMPLE
  pwsh launch-debug-chrome.ps1 -Browser msedge # Microsoft Edge instead of Chrome
#>
[CmdletBinding()]
param(
  [int]$Port = 9333,
  [string]$ProfileDir = (Join-Path $env:USERPROFILE '.chrome-debug-profile'),
  [ValidateSet('chrome', 'msedge')]
  [string]$Browser = 'chrome',
  [string]$Session = ''
)

$ErrorActionPreference = 'Stop'
$Pinned = $PSBoundParameters.ContainsKey('Port')

function Test-PortInUse {
  param([int]$P)
  [bool](Get-NetTCPConnection -LocalPort $P -State Listen -ErrorAction SilentlyContinue)
}

function Get-CdpWs {
  param([int]$P)
  try {
    (Invoke-RestMethod -Uri "http://127.0.0.1:$P/json/version" -TimeoutSec 2).webSocketDebuggerUrl
  } catch {
    $null
  }
}

# Port this profile is currently debugging on, per line 1 of its DevToolsActivePort
# file. Chrome runs ONE instance per profile, so if it is already up elsewhere we
# reuse that port rather than fail. The file can be stale; callers verify with Get-CdpWs.
function Get-ProfileActivePort {
  $f = Join-Path $ProfileDir 'DevToolsActivePort'
  if (Test-Path $f) { (Get-Content $f -TotalCount 1) -as [int] }
}

function Start-DebugBrowser {
  param([int]$P)
  $cliArgs = @(
    "--remote-debugging-port=$P",
    '--remote-allow-origins=*',
    "--user-data-dir=$ProfileDir",
    '--no-first-run'
  )
  # 'chrome'/'msedge' resolve via the App Paths registry on standard installs.
  $exe = if ($Browser -eq 'msedge') { 'msedge' } else { 'chrome' }
  try {
    Start-Process -FilePath $exe -ArgumentList $cliArgs | Out-Null
  } catch {
    $fallbacks = if ($Browser -eq 'msedge') {
      @("$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
        "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe")
    } else {
      @("$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
        "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
        "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe")
    }
    $path = $fallbacks | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $path) {
      Write-Error "could not find $Browser. Install it or add it to PATH."
      exit 1
    }
    Start-Process -FilePath $path -ArgumentList $cliArgs | Out-Null
  }
}

# 1) Reuse: is our debug endpoint already serving CDP on the chosen port?
$ws = Get-CdpWs -P $Port
if ($ws) {
  Write-Host "reuse: CDP already up on port $Port" -ForegroundColor DarkGray
} else {
  # 2) Chosen port held by a foreign (non-CDP) process?
  if (Test-PortInUse -P $Port) {
    if ($Pinned) {
      Write-Error "port $Port is held by another process and is not a CDP endpoint. Pick a different -Port or free it (Get-NetTCPConnection -LocalPort $Port)."
      exit 1
    }
    # auto mode: scan upward for our CDP (reuse) or a free port (launch)
    $base = $Port
    $found = ''
    for ($i = 0; $i -lt 20; $i++) {
      $Port++
      $ws = Get-CdpWs -P $Port
      if ($ws) { $found = 'reuse'; break }
      if (-not (Test-PortInUse -P $Port)) { $found = 'free'; break }
    }
    if ($found -eq 'reuse') {
      Write-Host "reuse: CDP already up on port $Port" -ForegroundColor DarkGray
    } elseif ($found -eq 'free') {
      Write-Host "note: port $base busy; falling back to free port $Port" -ForegroundColor DarkGray
    } else {
      Write-Error "no free port found in $($base + 1)..$Port"
      exit 1
    }
  }

  # 3) Launch on the resolved free port, then wait for the endpoint (~10s).
  if (-not $ws) {
    Start-DebugBrowser -P $Port
    for ($i = 0; $i -lt 20; $i++) {
      $ws = Get-CdpWs -P $Port
      if ($ws) { break }
      Start-Sleep -Milliseconds 500
    }
    # The launch can be a no-op if this profile is ALREADY running on another port
    # (Chrome forwards to the live instance and ignores --remote-debugging-port).
    # In that case, recover by reusing the profile's actual debugging port.
    if (-not $ws) {
      $ap = Get-ProfileActivePort
      if ($ap) {
        $aws = Get-CdpWs -P $ap
        if ($aws) {
          $Port = $ap; $ws = $aws
          Write-Host "note: profile already running on port $ap; reusing it" -ForegroundColor DarkGray
        }
      }
    }
    if (-not $ws) {
      Write-Error "CDP did not come up on port $Port within ~10s. Is the profile '$ProfileDir' already running? Close it, or attach to its active port."
      exit 1
    }
  }
}

Write-Output "PORT=$Port"
Write-Output "WS=$ws"
if ($Session) {
  playwright-cli attach --cdp="$ws" -s="$Session"
  Write-Host "attached playwright-cli session '$Session' on port $Port" -ForegroundColor DarkGray
} else {
  Write-Host "next: playwright-cli attach --cdp=`"$ws`" -s=<name>" -ForegroundColor DarkGray
}
