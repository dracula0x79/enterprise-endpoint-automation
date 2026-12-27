<#
.SYNOPSIS
    Install Splunk Universal Forwarder using a batch file supplied by the security team.
.NOTES
    Nexthink execution context: Local System
    Status: lab version. Test on a non-production device first.
.EXAMPLE
    .\Install-SplunkForwarder.ps1 -PackagePath \\fileserver.example\Apps\Splunk -BatchSha256 <hash> -WhatIf
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$PackagePath,   # folder with the batch file and MSI
    [Parameter(Mandatory)][ValidatePattern('^[A-Fa-f0-9]{64}$')][string]$BatchSha256,
    [string]$BatchName = 'install.bat',
    [int]$TimeoutMinutes = 20
)

$ErrorActionPreference = 'Stop'
$LogFile = Join-Path $env:windir 'Temp\EA-Splunk.log'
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

$stage = $null
try {
    if (Get-Service -Name SplunkForwarder -ErrorAction SilentlyContinue) { Write-Result 'Status' 'AlreadyInstalled'; exit 0 }
    if (-not $PSCmdlet.ShouldProcess($env:COMPUTERNAME, 'Install Splunk Universal Forwarder')) { exit 0 }

    $stage = New-SecureStage
    Copy-Item -Path (Join-Path $PackagePath '*') -Destination $stage -Recurse
    $batch = Join-Path $stage $BatchName
    # Batch files cannot carry an Authenticode signature, so pin the approved hash.
    if ((Get-FileHash -Path $batch -Algorithm SHA256).Hash -ne $BatchSha256) { throw 'Batch file hash does not match the approved version.' }
    Get-ChildItem -Path $stage -Filter *.msi -Recurse | ForEach-Object { Assert-Signature $_.FullName 'Splunk' }

    $out = Join-Path $env:windir 'Temp\EA-Splunk-batch.log'
    $p = Start-Process cmd.exe -ArgumentList "/c `"`"$batch`" > `"$out`" 2>&1`"" -WorkingDirectory $stage -PassThru
    $null = $p.Handle
    if (-not $p.WaitForExit($TimeoutMinutes * 60000)) { $stage = $null; throw 'Batch file timed out.' }
    if (@(0, 3010) -notcontains $p.ExitCode) { throw "Batch exit code $($p.ExitCode)." }

    $svc = Get-Service -Name SplunkForwarder
    $svc.WaitForStatus('Running', [timespan]::FromMinutes(2))
    Write-Result 'Status' 'Installed-Running'
    exit 0
}
catch { Write-Log "ERROR $_"; Write-Result 'Status' "Failed: $_"; exit 1 }
finally { if ($stage) { Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue } }
