<#
.SYNOPSIS
Nexthink Remote Action - Uninstall & Reinstall Office via ODT
Stages the ODT source locally before running, with a user-facing
save warning (default 120s) before closing apps.
.NOTES
Designed to run as SYSTEM (non-interactive, Session 0).
Auto-save via COM (GetActiveObject) is best-effort only: when this
script runs as SYSTEM, it cannot attach to the interactive user's
Running Object Table (session isolation), so that block will almost
always fall through to the WARN branch. The msg.exe warning path
(used automatically when non-interactive) is what actually protects
the user's work - do not rely on the COM save block when running
as SYSTEM. The WPF save-warning dialog only renders when the
script is actually running interactively.
#>
param(
[string]$OfficeSharePath = "\\fileserver.example\Office2024",
[string]$LocalStagingRoot = "C:\Temp\OfficeODT_Staging",
[int]$WarningSeconds = 120
)
$LogDir = "C:\Temp"
$LogFile = Join-Path $LogDir "Office_Reinstall_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"
$OfficeProcesses = @(
"WINWORD", "EXCEL", "POWERPNT", "OUTLOOK", "ONENOTE",
"MSACCESS", "MSPUB", "VISIO", "WINPROJ", "Lync",
"Teams", "OfficeClickToRun", "AppVShNotify"
)
if (-not (Test-Path $LogDir)) {
New-Item -Path $LogDir -ItemType Directory -Force | Out-Null
}
function Write-Log {
param([string]$Message, [string]$Level = "INFO")
$line = "[{0}] [{1}] {2}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Level, $Message
Add-Content -Path $LogFile -Value $line
Write-Host $line
}
function Return-Result {
param([string]$Status, [string]$Message, [int]$ExitCode)
$result = [PSCustomObject]@{
Status = $Status
Message = $Message
LogFile = $LogFile
Timestamp = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
}
Write-Output $result
exit $ExitCode
}
function Test-OfficeInstalled {
$c2rKey = "HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration"
if (Test-Path $c2rKey) {
$props = Get-ItemProperty -Path $c2rKey -ErrorAction SilentlyContinue
if ($props.ProductReleaseIds -or $props.VersionToReport) { return $true }
}
return $false
}
function Get-ActiveSessionId {
try {
$output = quser 2>$null
if ($output) {
foreach ($line in $output) {
if ($line -match '(\d+)\s+Active') { return $Matches[1] }
}
}
}
catch {}
return $null
}
function Copy-OfficeSourceLocally {
param([string]$SharePath, [string]$LocalRoot)
Write-Log "===== Staging Office source locally ====="
Write-Log "Source (share): $SharePath"
Write-Log "Destination (local): $LocalRoot"
if (-not (Test-Path $SharePath)) { throw "Office share path not reachable: $SharePath" }
if (Test-Path $LocalRoot) {
Write-Log "Existing local staging folder found - removing it before fresh copy"
try {
Remove-Item -Path $LocalRoot -Recurse -Force -ErrorAction Stop
Write-Log " -> Removed stale staging folder: $LocalRoot"
}
catch { throw "Failed to remove stale staging folder '$LocalRoot': $($_.Exception.Message)" }
}
New-Item -Path $LocalRoot -ItemType Directory -Force | Out-Null
$robocopyLog = Join-Path $LogDir "Robocopy_OfficeStage_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"
$robocopyArgs = @(
"`"$SharePath`""
"`"$LocalRoot`""
"/E", "/Z", "/R:3", "/W:5", "/NFL", "/NDL", "/NP"
"/LOG:`"$robocopyLog`""
)
Write-Log "Running: robocopy $($robocopyArgs -join ' ')"
$proc = Start-Process -FilePath "robocopy.exe" -ArgumentList $robocopyArgs -Wait -PassThru -WindowStyle Hidden
$rc = $proc.ExitCode
if ($rc -ge 8) { throw "Robocopy failed while staging Office source (exit code $rc). See $robocopyLog" }
Write-Log "Robocopy completed with exit code $rc (0-7 = success). Detailed log: $robocopyLog"
$localSetup = Join-Path $LocalRoot "setup.exe"
$localInstallConfig = Join-Path $LocalRoot "configuration.xml"
$localUninstallConfig = Join-Path $LocalRoot "configuration-uninstall.xml"
if (-not (Test-Path $localSetup)) { throw "setup.exe missing from local staging folder after copy: $localSetup" }
if (-not (Test-Path $localInstallConfig)) { throw "configuration.xml missing from local staging folder after copy: $localInstallConfig" }
if (-not (Test-Path $localUninstallConfig)) {
Write-Log "configuration-uninstall.xml not found locally - generating it"
$uninstallXmlContent = @"
<Configuration>
<Remove All="TRUE" />
<Display Level="None" AcceptEULA="TRUE" />
</Configuration>
"@
Set-Content -Path $localUninstallConfig -Value $uninstallXmlContent -Encoding UTF8
Write-Log "Created: $localUninstallConfig"
}
Write-Log "===== Office source staged successfully ====="
return [PSCustomObject]@{
SetupExe = $localSetup
InstallConfigXml = $localInstallConfig
UninstallConfigXml = $localUninstallConfig
}
}
function Remove-LocalStaging {
param([string]$LocalRoot)
$normalized = $LocalRoot.TrimEnd('\')
if ($normalized -ieq "C:\Temp" -or $normalized -match '^[A-Za-z]:\\?$') {
Write-Log "Refusing to delete '$LocalRoot' - looks like a root/shared temp folder, not a dedicated staging subfolder" "ERROR"
return
}
if (Test-Path $LocalRoot) {
try {
Remove-Item -Path $LocalRoot -Recurse -Force -ErrorAction Stop
Write-Log "Removed local staging folder: $LocalRoot"
}
catch { Write-Log "Could not remove local staging folder '$LocalRoot': $($_.Exception.Message)" "WARN" }
}
}
function Show-SaveWarning {
param([int]$Seconds)
if ([Environment]::UserInteractive) {
Write-Log "Session is interactive - showing WPF popup"
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
Title="IT Department - Office Maintenance"
Width="560"
SizeToContent="Height"
WindowStartupLocation="CenterScreen"
ResizeMode="NoResize"
WindowStyle="None"
AllowsTransparency="True"
Background="Transparent"
Topmost="True">
<Border CornerRadius="12" Background="White" BorderBrush="#1F6FEB" BorderThickness="0">
<Border.Effect>
<DropShadowEffect Color="#33000000" BlurRadius="24" ShadowDepth="4"/>
</Border.Effect>
<Grid>
<Grid.RowDefinitions>
<RowDefinition Height="Auto"/>
<RowDefinition Height="Auto"/>
<RowDefinition Height="Auto"/>
<RowDefinition Height="Auto"/>
</Grid.RowDefinitions>
<Border Grid.Row="0" Background="#1F6FEB" CornerRadius="12,12,0,0" Padding="18,14">
<Grid>
<Grid.ColumnDefinitions>
<Grid.ColumnDefinition Width="Auto"/>
<Grid.ColumnDefinition Width="*"/>
</Grid.ColumnDefinitions>
<TextBlock Grid.Column="0" Text="!" FontSize="26" FontWeight="Bold" Foreground="White" VerticalAlignment="Center" Margin="0,0,12,0"/>
<StackPanel Grid.Column="1" VerticalAlignment="Center">
<TextBlock Text="Restart / Reinstall Required" Foreground="White" FontSize="16" FontWeight="SemiBold"/>
<TextBlock Text="IT Department - Office Maintenance" Foreground="#DCE9FF" FontSize="11" Margin="0,2,0,0"/>
</StackPanel>
</Grid>
</Border>
<StackPanel Grid.Row="1" Margin="24,22,24,18">
<TextBlock Text="Microsoft Office will be reinstalled on this computer." FontSize="15" FontWeight="Bold" Foreground="#1F2328" TextAlignment="Center" HorizontalAlignment="Stretch" TextWrapping="Wrap" Margin="0,0,0,10"/>
<TextBlock Text="Please save your open work now." FontSize="13.5" FontWeight="SemiBold" Foreground="#1F2328" TextAlignment="Center" HorizontalAlignment="Stretch" Margin="0,0,0,18"/>
<TextBlock Name="CountdownText" Text="" FontSize="13.5" FontWeight="Bold" Foreground="#DC2626" TextAlignment="Center" HorizontalAlignment="Stretch" Margin="0,0,0,10"/>
<ProgressBar Name="CountdownBar" Height="8" Minimum="0" Margin="0,0,0,18"/>
</StackPanel>
<Border Grid.Row="2" Height="1" Background="#E5E7EB"/>
<StackPanel Grid.Row="3" Orientation="Horizontal" HorizontalAlignment="Right" Margin="24,16,24,18" Name="ButtonPanel"/>
</Grid>
</Border>
</Window>
"@
$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)
$countdownText = $window.FindName("CountdownText")
$progressBar = $window.FindName("CountdownBar")
$panel = $window.FindName("ButtonPanel")
$progressBar.Maximum = $Seconds
$progressBar.Value = $Seconds
$continueBtn = New-Object System.Windows.Controls.Button
$continueBtn.Content = "I've saved my work - Continue Now"
$continueBtn.Padding = New-Object System.Windows.Thickness(18,8,18,8)
$continueBtn.FontSize = 12.5
$continueBtn.FontWeight = "SemiBold"
$continueBtn.Cursor = [System.Windows.Input.Cursors]::Hand
$continueBtn.Background = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#DC2626")
$continueBtn.Foreground = [System.Windows.Media.Brushes]::White
$continueBtn.BorderBrush = [System.Windows.Media.Brushes]::Transparent
$continueBtn.Add_Click({ param($s,$e); $window.Close() })
$panel.Children.Add($continueBtn) | Out-Null
$script:remaining = $Seconds
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(1)
$timer.Add_Tick({
$script:remaining--
$progressBar.Value = [Math]::Max($script:remaining, 0)
$ts = [TimeSpan]::FromSeconds([Math]::Max($script:remaining, 0))
$countdownText.Text = "Closing automatically in {0:mm\:ss}" -f $ts
if ($script:remaining -le 0) { $timer.Stop(); $window.Close() }
})
$countdownText.Text = "Closing automatically in {0:mm\:ss}" -f ([TimeSpan]::FromSeconds($Seconds))
$window.Add_Loaded({ $timer.Start() })
$window.ShowDialog() | Out-Null
}
else {
Write-Log "Session is non-interactive (SYSTEM) - using msg.exe to notify the active session"
$sessionId = Get-ActiveSessionId
if ($sessionId) {
$message = "IT Department: Microsoft Office will be reinstalled on this computer in $Seconds seconds. Please save your open work now."
Write-Log "Sending msg.exe notification to session ID $sessionId ($Seconds s, waiting for ack/timeout)"
try {
& msg.exe $sessionId /time:$Seconds /w $message 2>&1 | Out-Null
Write-Log "msg.exe notification completed (acknowledged or timed out)"
}
catch {
Write-Log "msg.exe failed: $($_.Exception.Message) - falling back to plain wait" "WARN"
Start-Sleep -Seconds $Seconds
}
}
else {
Write-Log "No active interactive session found - cannot notify a user; waiting $Seconds s as a safety buffer" "WARN"
Start-Sleep -Seconds $Seconds
}
}
}
function Clear-OfficeCache {
Write-Log "===== Starting Office cache cleanup ====="
try {
$systemCachePaths = @(
"$env:LOCALAPPDATA\Microsoft\Office\16.0\OfficeFileCache",
"$env:LOCALAPPDATA\Microsoft\Office\16.0\Wef",
"$env:LOCALAPPDATA\Microsoft\Office\16.0\OfficeCache",
"$env:LOCALAPPDATA\Microsoft\Office\16.0\WebServiceCache"
)
foreach ($cachePath in $systemCachePaths) {
if (Test-Path $cachePath) {
try {
Remove-Item -Path $cachePath -Recurse -Force -ErrorAction Stop
Write-Log " -> Removed SYSTEM Office cache: $cachePath"
}
catch { Write-Log " -> Could not remove SYSTEM cache: $cachePath - $($_.Exception.Message)" "WARN" }
}
}
$profiles = Get-CimInstance Win32_UserProfile | Where-Object { $_.LocalPath -and -not $_.Special }
foreach ($profile in $profiles) {
$profilePath = $profile.LocalPath
Write-Log "Checking Office cache for profile: $profilePath"
$userCachePaths = @(
"$profilePath\AppData\Local\Microsoft\Office\16.0\OfficeFileCache",
"$profilePath\AppData\Local\Microsoft\Office\16.0\Wef",
"$profilePath\AppData\Local\Microsoft\Office\16.0\OfficeCache",
"$profilePath\AppData\Local\Microsoft\Office\16.0\WebServiceCache"
)
foreach ($cachePath in $userCachePaths) {
if (Test-Path $cachePath) {
try {
Remove-Item -Path $cachePath -Recurse -Force -ErrorAction Stop
Write-Log " -> Removed Office cache: $cachePath"
}
catch { Write-Log " -> Could not remove cache: $cachePath - $($_.Exception.Message)" "WARN" }
}
}
$officeTempPath = "$profilePath\AppData\Local\Temp"
if (Test-Path $officeTempPath) {
try {
$officeTempFiles = Get-ChildItem -Path $officeTempPath -Force -ErrorAction SilentlyContinue |
Where-Object { $_.Name -match "^(Office|MSO|Word|Excel|PowerPoint)" }
foreach ($item in $officeTempFiles) {
try {
Remove-Item -Path $item.FullName -Recurse -Force -ErrorAction Stop
Write-Log " -> Removed Office temp item: $($item.FullName)"
}
catch { Write-Log " -> Could not remove temp item: $($item.FullName)" "WARN" }
}
}
catch { Write-Log " -> Could not scan user temp folder: $officeTempPath" "WARN" }
}
}
Write-Log "===== Office cache cleanup completed ====="
}
catch { Write-Log "Office cache cleanup encountered an unexpected error: $($_.Exception.Message)" "WARN" }
}
try {
Write-Log "===== Starting Remote Action: Uninstall/Reinstall Office ====="
Write-Log "Share source: $OfficeSharePath"
Write-Log "Local staging root: $LocalStagingRoot"
$staged = Copy-OfficeSourceLocally -SharePath $OfficeSharePath -LocalRoot $LocalStagingRoot
$SetupExe = $staged.SetupExe
$InstallConfigXml = $staged.InstallConfigXml
$UninstallConfigXml = $staged.UninstallConfigXml
$officeInstalled = Test-OfficeInstalled
Write-Log "Office installed (ClickToRun detected): $officeInstalled"
$runningApps = Get-Process -Name $OfficeProcesses -ErrorAction SilentlyContinue
if ($runningApps) {
Write-Log "Office app(s) running - warning the user ($WarningSeconds s)"
Show-SaveWarning -Seconds $WarningSeconds
Write-Log "Warning phase complete - proceeding"
}
else { Write-Log "No Office applications are currently open - skipping warning" }
Write-Log "Attempting to save any open documents before closing apps (best-effort, requires an interactive user session) ..."
if (Get-Process -Name "WINWORD" -ErrorAction SilentlyContinue) {
try {
$word = [Runtime.InteropServices.Marshal]::GetActiveObject("Word.Application")
foreach ($doc in $word.Documents) {
try {
if (-not $doc.Saved) {
if ($doc.Path -ne "") { $doc.Save(); Write-Log " -> Saved Word document: $($doc.Name)" }
else { Write-Log " -> New Word document with no save path: $($doc.Name) - cannot auto-save" "WARN" }
}
}
catch { Write-Log " -> Failed to save Word document $($doc.Name): $($_.Exception.Message)" "WARN" }
}
}
catch { Write-Log " -> Could not connect to Word via COM: $($_.Exception.Message)" "WARN" }
}
if (Get-Process -Name "EXCEL" -ErrorAction SilentlyContinue) {
try {
$excel = [Runtime.InteropServices.Marshal]::GetActiveObject("Excel.Application")
foreach ($wb in $excel.Workbooks) {
try {
if (-not $wb.Saved) {
if ($wb.Path -ne "") { $wb.Save(); Write-Log " -> Saved Excel workbook: $($wb.Name)" }
else { Write-Log " -> New Excel workbook with no save path: $($wb.Name) - cannot auto-save" "WARN" }
}
}
catch { Write-Log " -> Failed to save Excel workbook $($wb.Name): $($_.Exception.Message)" "WARN" }
}
}
catch { Write-Log " -> Could not connect to Excel via COM: $($_.Exception.Message)" "WARN" }
}
if (Get-Process -Name "POWERPNT" -ErrorAction SilentlyContinue) {
try {
$ppt = [Runtime.InteropServices.Marshal]::GetActiveObject("PowerPoint.Application")
foreach ($pres in $ppt.Presentations) {
try {
if (-not $pres.Saved) {
if ($pres.Path -ne "") { $pres.Save(); Write-Log " -> Saved PowerPoint presentation: $($pres.Name)" }
else { Write-Log " -> New PowerPoint presentation with no save path: $($pres.Name) - cannot auto-save" "WARN" }
}
}
catch { Write-Log " -> Failed to save PowerPoint presentation $($pres.Name): $($_.Exception.Message)" "WARN" }
}
}
catch { Write-Log " -> Could not connect to PowerPoint via COM: $($_.Exception.Message)" "WARN" }
}
Write-Log "Finished auto-save attempt - checking for open processes"
$runningApps = Get-Process -Name $OfficeProcesses -ErrorAction SilentlyContinue
if ($runningApps) {
Write-Log "Detected $($runningApps.Count) running Office process(es) - closing them"
foreach ($proc in $runningApps) {
try {
if ($proc.CloseMainWindow()) { Write-Log " -> Requested graceful close for process: $($proc.ProcessName) (PID $($proc.Id))" }
else { Write-Log " -> $($proc.ProcessName) (PID $($proc.Id)) has no main window - will be force-closed" }
}
catch { Write-Log " -> Graceful close failed for $($proc.ProcessName): $($_.Exception.Message)" "WARN" }
}
Start-Sleep -Seconds 10
$stillRunning = Get-Process -Name $OfficeProcesses -ErrorAction SilentlyContinue
if ($stillRunning) {
Write-Log "$($stillRunning.Count) process(es) still running - forcing close" "WARN"
foreach ($proc in $stillRunning) {
try {
Stop-Process -Id $proc.Id -Force -ErrorAction Stop
Write-Log " -> Force-closed $($proc.ProcessName) (PID $($proc.Id))"
}
catch { Write-Log " -> Could not close $($proc.ProcessName) (PID $($proc.Id)): $($_.Exception.Message)" "ERROR" }
}
}
else { Write-Log "All Office applications closed successfully (graceful close)" }
}
else { Write-Log "No Office applications are open - proceeding directly" }
if ($officeInstalled) {
Write-Log "Starting Office uninstall (from local staging copy) ..."
$uninstallArgs = @("/configure", "`"$UninstallConfigXml`"")
$uninstallProcess = Start-Process -FilePath $SetupExe -ArgumentList $uninstallArgs -WorkingDirectory $LocalStagingRoot -Wait -PassThru -WindowStyle Hidden
Write-Log "Uninstall finished - Exit Code: $($uninstallProcess.ExitCode)"
if ($uninstallProcess.ExitCode -ne 0) { Write-Log "Warning: uninstall returned a non-zero exit code - continuing with cleanup/install anyway" "WARN" }
Start-Sleep -Seconds 5
Clear-OfficeCache
Start-Sleep -Seconds 5
}
else { Write-Log "Office not detected on this machine - skipping uninstall step" }
Write-Log "Starting Office install (from local staging copy) ..."
$installArgs = @("/configure", "`"$InstallConfigXml`"")
$installProcess = Start-Process -FilePath $SetupExe -ArgumentList $installArgs -WorkingDirectory $LocalStagingRoot -Wait -PassThru -WindowStyle Hidden
Write-Log "Install finished - Exit Code: $($installProcess.ExitCode)"
Remove-LocalStaging -LocalRoot $LocalStagingRoot
if ($installProcess.ExitCode -eq 0) {
Write-Log "===== Operation completed successfully ====="
Return-Result -Status "Success" -Message "Office uninstalled, cache cleaned and reinstalled successfully (via local staging copy)" -ExitCode 0
}
else {
Write-Log "===== Install step failed - Exit Code: $($installProcess.ExitCode) =====" "ERROR"
Return-Result -Status "Failed" -Message "Install step failed with exit code $($installProcess.ExitCode)" -ExitCode $installProcess.ExitCode
}
}
catch {
Write-Log "Unexpected exception: $($_.Exception.Message)" "ERROR"
Remove-LocalStaging -LocalRoot $LocalStagingRoot
Return-Result -Status "Failed" -Message $_.Exception.Message -ExitCode 1
}
