<#
.SYNOPSIS
    Inventory Outlook PST files in local user profiles (report only).
.NOTES
    Nexthink execution context: Local System
    Status: lab version. Test on a non-production device first.
.EXAMPLE
    .\Find-PstFile.ps1
#>

$ErrorActionPreference = 'Stop'
$LogFile = Join-Path $env:windir 'Temp\EA-Pst.log'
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
    $root = Join-Path $env:SystemDrive 'Users'
    $found = @(Get-ChildItem -Path $root -Filter *.pst -Recurse -File -ErrorAction SilentlyContinue |
               Where-Object { $_.Extension -eq '.pst' })
    $totalMB = [math]::Round((($found | Measure-Object Length -Sum).Sum) / 1MB, 1)
    Write-Result 'PstCount' "$($found.Count)"
    Write-Result 'PstTotalMB' "$totalMB"
    # Paths contain user names, so they stay in the local log and are not sent out.
    $found | ForEach-Object { Write-Log $_.FullName }
    exit 0
}
catch { Write-Log "ERROR $_"; Write-Result 'PstCount' "Error: $_"; exit 1 }
