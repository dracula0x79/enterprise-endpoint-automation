<#
.SYNOPSIS
    Clean old temp files and repair the Windows image only when needed.
.NOTES
    Nexthink execution context: Local System
    Status: lab version. Test on a non-production device first.
.EXAMPLE
    .\Invoke-EndpointHealth.ps1 -WhatIf
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [int]$TempThresholdMB = 1024,
    [int]$OlderThanDays = 7
)

$ErrorActionPreference = 'Stop'
$LogFile = Join-Path $env:windir 'Temp\EA-Health.log'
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
    $temp = Join-Path $env:windir 'Temp'
    $cutoff = (Get-Date).AddDays(-$OlderThanDays)
    $files = @(Get-ChildItem -Path $temp -Recurse -File -Force -ErrorAction SilentlyContinue)
    $sizeMB = [math]::Round((($files | Measure-Object Length -Sum).Sum) / 1MB)
    $removed = 0

    if ($sizeMB -ge $TempThresholdMB) {
        foreach ($f in $files) {
            if ($f.LastWriteTime -ge $cutoff -or $f.Name -like 'EA-*') { continue }
            if ($PSCmdlet.ShouldProcess($f.FullName, 'Delete')) {
                try { Remove-Item -LiteralPath $f.FullName -Force; $removed++ }
                catch { Write-Log "In use or protected: $($f.FullName)" }
            }
        }
    }
    Write-Result 'TempSizeMB' "$sizeMB"
    Write-Result 'FilesRemoved' "$removed"

    $state = "$((Repair-WindowsImage -Online -ScanHealth).ImageHealthState)"
    Write-Log "Image health: $state"
    if ($state -eq 'Repairable' -and $PSCmdlet.ShouldProcess('Windows image', 'RestoreHealth + SFC')) {
        $state = "$((Repair-WindowsImage -Online -RestoreHealth).ImageHealthState)"
        & sfc.exe /scannow | Out-Null
        Write-Log "SFC exit code $LASTEXITCODE (details in CBS.log)"
    }
    Write-Result 'ImageHealth' $state
    exit 0
}
catch { Write-Log "ERROR $_"; Write-Result 'ImageHealth' "Failed: $_"; exit 1 }
