<#
.SYNOPSIS
    Repair the WebView2 Runtime with the offline Evergreen installer.
.NOTES
    Nexthink execution context: Local System
    Status: lab version. Test on a non-production device first.
.EXAMPLE
    .\Repair-WebView2.ps1 -InstallerPath \\fileserver.example\Apps\MicrosoftEdgeWebView2RuntimeInstallerX64.exe -WhatIf
#>

[CmdletBinding(SupportsShouldProcess)]
param([Parameter(Mandatory)][string]$InstallerPath)

$ErrorActionPreference = 'Stop'
$LogFile = Join-Path $env:windir 'Temp\EA-WebView2Repair.log'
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

# Staging folder writable by SYSTEM and Administrators only. Running installers
# as SYSTEM from a user-writable folder allows local privilege escalation.
function New-SecureStage {
    $root = Join-Path $env:ProgramData 'EA-Staging'
    $path = Join-Path $root ([guid]::NewGuid().ToString())
    New-Item -ItemType Directory -Path $root -Force | Out-Null
    & icacls.exe $root /setowner '*S-1-5-32-544' | Out-Null
    & icacls.exe $root /inheritance:r /grant:r '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Could not secure the staging folder.' }
    New-Item -ItemType Directory -Path $path | Out-Null
    return $path
}

function Assert-Signature([string]$Path, [string]$Publisher) {
    $sig = Get-AuthenticodeSignature -FilePath $Path
    if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notlike "*$Publisher*") {
        throw "Signature check failed for $Path (status: $($sig.Status))."
    }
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

$stage = $null
try {
    $before = Get-WebView2State
    if ($before -eq 'Healthy') { Write-Result 'Status' 'NoActionNeeded'; exit 0 }
    if (-not $PSCmdlet.ShouldProcess($env:COMPUTERNAME, "Repair WebView2 (state: $before)")) { exit 0 }

    $stage = New-SecureStage
    $local = Join-Path $stage 'WebView2Setup.exe'
    Copy-Item -Path $InstallerPath -Destination $local
    Assert-Signature $local 'Microsoft Corporation'

    # A stale registration can make the installer think nothing is wrong.
    if ($before -eq 'Broken') {
        foreach ($key in $clientKeys) {
            if (Test-Path $key) {
                $backup = Join-Path $env:windir ("Temp\EA-WebView2-{0}.reg" -f [guid]::NewGuid())
                & reg.exe export ($key -replace '^HKLM:', 'HKLM') $backup /y | Out-Null
                if ($LASTEXITCODE -ne 0) { throw 'Registry backup failed.' }
                Remove-Item -Path $key -Recurse -Force
            }
        }
    }

    $p = Start-Process -FilePath $local -ArgumentList '/silent /install' -Wait -PassThru
    Write-Log "Installer exit code $($p.ExitCode)"
    $after = Get-WebView2State
    if ($after -ne 'Healthy') { throw "Still $after after install (exit $($p.ExitCode))." }
    Write-Result 'Status' 'Repaired'
    exit 0
}
catch { Write-Log "ERROR $_"; Write-Result 'Status' "Failed: $_"; exit 1 }
finally { if ($stage) { Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue } }
