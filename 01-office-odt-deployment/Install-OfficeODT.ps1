<#
.SYNOPSIS
    Deploy Office / Visio / Project 2024 with the Office Deployment Tool, using local staging.
.NOTES
    Nexthink execution context: Local System
    Status: lab version. Test on a non-production device first.
.EXAMPLE
    .\Install-OfficeODT.ps1 -SourcePath \\fileserver.example\Office2024 -Product Office -WhatIf
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$SourcePath,   # folder with setup.exe and the Office\ source
    [ValidateSet('Office','Visio','Project')][string]$Product = 'Office',
    [ValidateSet('64','32')][string]$Edition = '64',
    [int]$MinimumFreeGB = 10
)

$ErrorActionPreference = 'Stop'
$LogFile = Join-Path $env:windir 'Temp\EA-Office.log'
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

$productId = @{ Office = 'ProPlus2024Volume'; Visio = 'VisioPro2024Volume'; Project = 'ProjectPro2024Volume' }[$Product]
$c2rKey = 'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration'

function Test-ProductInstalled {
    $ids = (Get-ItemProperty -Path $c2rKey -ErrorAction SilentlyContinue).ProductReleaseIds
    return [bool]($ids -and ($ids -split ',') -contains $productId)
}

$stage = $null
try {
    if (Test-ProductInstalled) { Write-Result 'Status' 'AlreadyInstalled'; exit 0 }

    $free = (Get-PSDrive -Name $env:SystemDrive.TrimEnd(':')).Free / 1GB
    if ($free -lt $MinimumFreeGB) { throw "Not enough disk space: $([math]::Round($free,1)) GB free." }
    if (-not (Test-Path (Join-Path $SourcePath 'setup.exe'))) { throw 'Source is not reachable or setup.exe is missing.' }
    if (-not $PSCmdlet.ShouldProcess($env:COMPUTERNAME, "Install $productId")) { exit 0 }

    $stage = New-SecureStage
    Write-Log "Copying source to $stage"
    Copy-Item -Path (Join-Path $SourcePath '*') -Destination $stage -Recurse -Force
    $setup = Join-Path $stage 'setup.exe'
    Assert-Signature $setup 'Microsoft Corporation'

    $xml = Join-Path $stage 'configuration.xml'
    @"
<Configuration>
  <Add SourcePath="$stage" OfficeClientEdition="$Edition" Channel="PerpetualVL2024">
    <Product ID="$productId"><Language ID="MatchOS" Fallback="en-us" /></Product>
  </Add>
  <Display Level="None" AcceptEULA="TRUE" />
  <Property Name="FORCEAPPSHUTDOWN" Value="FALSE" />
</Configuration>
"@ | Set-Content -Path $xml -Encoding UTF8

    $p = Start-Process -FilePath $setup -ArgumentList "/configure `"$xml`"" -Wait -PassThru
    Write-Log "setup.exe exit code $($p.ExitCode)"
    if ($p.ExitCode -ne 0 -or -not (Test-ProductInstalled)) { throw "Installation not verified (exit $($p.ExitCode))." }
    Write-Result 'Status' 'Installed'
    exit 0
}
catch {
    Write-Log "ERROR $_"; Write-Result 'Status' "Failed: $_"; exit 1
}
finally {
    if ($stage -and (Test-Path $stage)) { Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue }
}
