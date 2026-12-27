<#
.SYNOPSIS
    Detect a missing or broken WebView2 Runtime (registry vs. files on disk).
.NOTES
    Nexthink execution context: Local System
    Status: lab version. Test on a non-production device first.
.EXAMPLE
    .\Detect-WebView2.ps1
#>

$ErrorActionPreference = 'Stop'
$LogFile = Join-Path $env:windir 'Temp\EA-WebView2Detect.log'
if ($env:NEXTHINK) {
    Add-Type -Path (Join-Path $env:NEXTHINK 'RemoteActions\nxtremoteactions.dll')
}

function Write-Log([string]$Text) {
    Add-Content -Path $LogFile -Value ('{0:s} {1}' -f (Get-Date), $Text) -WhatIf:$false
}

# Sends a Nexthink output, or prints it when tested outside Nexthink.
function Write-Result([string]$Name, [string]$Value) {
    Write-Log "RESULT $Name=$Value"
    if ($env:NEXTHINK) { [Nxt]::WriteOutputString($Name, $Value) }
    else { Write-Output "$Name=$Value" }
}

$clientKeys = @(
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}',
    'HKLM:\SOFTWARE\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}'
)

# Healthy = a registered version AND its executable actually exists on disk.
function Get-WebView2State {
    $version = $null
    foreach ($key in $clientKeys) {
        $pv = (Get-ItemProperty -Path $key -ErrorAction SilentlyContinue).pv
        if ($pv -and $pv -ne '0.0.0.0') { $version = $pv; break }
    }
    if (-not $version) { return 'NotInstalled' }
    foreach ($base in @(${env:ProgramFiles(x86)}, $env:ProgramFiles)) {
        if (-not $base) { continue }
        if (Test-Path (Join-Path $base "Microsoft\EdgeWebView\Application\$version\msedgewebview2.exe")) { return 'Healthy' }
    }
    return 'Broken'
}

try { Write-Result 'State' (Get-WebView2State); exit 0 }
catch { Write-Log "ERROR $_"; Write-Result 'State' "Error: $_"; exit 1 }
