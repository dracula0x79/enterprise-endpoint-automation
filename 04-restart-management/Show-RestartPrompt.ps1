<#
.SYNOPSIS
    Ask the signed-in user to restart now or later.
.NOTES
    Nexthink execution context: Interactive user (a window created by SYSTEM is not visible to the user)
    Status: lab version. Test on a non-production device first.
.EXAMPLE
    .\Show-RestartPrompt.ps1 -DelayMinutes 5
#>

param([ValidateRange(1,60)][int]$DelayMinutes = 5)

$ErrorActionPreference = 'Stop'
$LogFile = Join-Path $env:TEMP 'EA-RestartPrompt.log'
if ($env:NEXTHINK) { Add-Type -Path (Join-Path $env:NEXTHINK 'RemoteActions\nxtremoteactions.dll') }
function Write-Result([string]$Name, [string]$Value) {
    Add-Content -Path $LogFile -Value ('{0:s} RESULT {1}={2}' -f (Get-Date), $Name, $Value)
    if ($env:NEXTHINK) { [Nxt]::WriteOutputString($Name, $Value) } else { Write-Output "$Name=$Value" }
}

try {
    Add-Type -AssemblyName System.Windows.Forms
    $text = "Your computer has been running for a long time and needs a restart.`n`n" +
            "Save your work first.`n`nYes = restart in $DelayMinutes minutes`nNo = remind me later"
    $answer = [System.Windows.Forms.MessageBox]::Show($text, 'IT Support', 'YesNo', 'Warning', 'Button2')
    if ($answer -eq 'Yes') {
        & shutdown.exe /r /t ($DelayMinutes * 60) /c 'Restart requested. Please save your work.'
        if ($LASTEXITCODE -ne 0) { throw "shutdown.exe returned $LASTEXITCODE" }
        Write-Result 'UserChoice' 'RestartScheduled'
    }
    else { Write-Result 'UserChoice' 'Postponed' }
    exit 0
}
catch { Add-Content $LogFile "$_"; Write-Result 'UserChoice' "Error: $_"; exit 1 }
