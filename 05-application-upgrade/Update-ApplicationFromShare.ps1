<#
.SYNOPSIS
    In-place upgrade of an EXE or MSI application from a file share (for example VPN or workspace clients).
.NOTES
    Nexthink execution context: Local System
    Status: lab version. Test on a non-production device first.
.EXAMPLE
    .\Update-ApplicationFromShare.ps1 -InstallerPath \\fileserver.example\Apps\GlobalProtect64.msi -DisplayName "GlobalProtect*" -TargetVersion 6.2.0 -Publisher "Palo Alto Networks" -WhatIf
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$InstallerPath,
    [Parameter(Mandatory)][string]$DisplayName,     # as shown in Programs and Features, wildcards allowed
    [Parameter(Mandatory)][version]$TargetVersion,
    [Parameter(Mandatory)][string]$Publisher,       # expected code-signing publisher
    [string]$ExeArguments = '/silent /noreboot',
    [int]$TimeoutMinutes = 20
)

$ErrorActionPreference = 'Stop'
$LogFile = Join-Path $env:windir 'Temp\EA-AppUpgrade.log'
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

function Get-InstalledVersion {
    $paths = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
             'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    Get-ItemProperty -Path $paths -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName -like $DisplayName -and $_.DisplayVersion } |
        ForEach-Object { $v = $null; if ([version]::TryParse($_.DisplayVersion, [ref]$v)) { $v } } |
        Sort-Object -Descending | Select-Object -First 1
}

$stage = $null
try {
    $current = Get-InstalledVersion
    if (-not $current) { Write-Result 'Status' 'NotInstalled-Skipped'; exit 0 }
    if ($current -ge $TargetVersion) { Write-Result 'Status' "UpToDate $current"; exit 0 }
    if (-not $PSCmdlet.ShouldProcess($DisplayName, "Upgrade $current to $TargetVersion")) { exit 0 }

    # Copy locally first: upgrading a VPN client can drop the network mid-install.
    $stage = New-SecureStage
    $local = Join-Path $stage (Split-Path $InstallerPath -Leaf)
    Copy-Item -Path $InstallerPath -Destination $local
    Assert-Signature $local $Publisher

    if ($local -like '*.msi') {
        $p = Start-Process msiexec.exe -ArgumentList "/i `"$local`" /qn /norestart /l*v `"$env:windir\Temp\EA-AppUpgrade-msi.log`"" -PassThru
    } else {
        $p = Start-Process -FilePath $local -ArgumentList $ExeArguments -PassThru
    }
    $null = $p.Handle   # keeps ExitCode available in Windows PowerShell 5.1
    if (-not $p.WaitForExit($TimeoutMinutes * 60000)) { $stage = $null; throw 'Installer timed out and is still running.' }
    if (@(0, 3010) -notcontains $p.ExitCode) { throw "Installer exit code $($p.ExitCode)." }

    if ($p.ExitCode -eq 3010) { Write-Result 'Status' 'Upgraded-RebootRequired' }
    else {
        $new = Get-InstalledVersion
        if (-not $new -or $new -lt $TargetVersion) { throw "Version after install is $new." }
        Write-Result 'Status' "Upgraded $new"
    }
    exit 0
}
catch { Write-Log "ERROR $_"; Write-Result 'Status' "Failed: $_"; exit 1 }
finally { if ($stage) { Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue } }
