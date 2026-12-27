<#
.SYNOPSIS
    Report device uptime and whether it exceeds a threshold.
.NOTES
    Nexthink execution context: Local System
    Status: lab version. Test on a non-production device first.
.EXAMPLE
    .\Get-DeviceUptime.ps1 -ThresholdDays 7
#>

param([string]$ThresholdDays = '7')

$ErrorActionPreference = 'Stop'
$LogFile = Join-Path $env:windir 'Temp\EA-Uptime.log'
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

try {
    $limit = 0
    if (-not [int]::TryParse($ThresholdDays, [ref]$limit) -or $limit -lt 0) { throw 'ThresholdDays must be 0 or more.' }
    $boot = (Get-CimInstance -ClassName Win32_OperatingSystem).LastBootUpTime
    $days = [math]::Floor(((Get-Date) - $boot).TotalDays)
    Write-Result 'UptimeDays' "$days"
    Write-Result 'RestartRecommended' "$($days -ge $limit)"
    exit 0
}
catch { Write-Log "ERROR $_"; Write-Result 'RestartRecommended' "Error: $_"; exit 1 }
