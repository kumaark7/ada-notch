# Run on a disposable Windows runner. Creates a mock legacy installation.
param(
    [Parameter(Mandatory)][string]$Installer,
    [Parameter(Mandatory)][string]$UpgradeInstaller,
    [Parameter(Mandatory)][string]$AdaExecutable
)

$ErrorActionPreference = 'Stop'
if ($env:RUNNER_ENVIRONMENT -ne 'github-hosted') {
    throw 'Run this test on a disposable GitHub-hosted Windows runner.'
}

$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$uninstallKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall'
$directory = Join-Path $env:LOCALAPPDATA 'Programs\FalseLight'
$legacy = Join-Path $env:LOCALAPPDATA 'Programs\Ada'
$originalKey = Join-Path $uninstallKey '{E46D4404-B66F-4756-A5D8-4A9FDA09DFB5}_is1'
$forkKey = Join-Path $uninstallKey '{5E069D6F-02A2-4B89-AD14-719207C770A7}_is1'
$profile = Join-Path $env:APPDATA 'FalseLight'
$legacyProfile = Join-Path $env:APPDATA 'Ada'
$legacyCache = Join-Path $env:LOCALAPPDATA 'Ada'

foreach ($path in $directory, $legacy, $profile, $legacyProfile, $legacyCache, $originalKey, $forkKey) {
    if (Test-Path -LiteralPath $path) { throw "Runner already contains fixture path $path" }
}
$existingRun = Get-ItemProperty -LiteralPath $runKey -ErrorAction SilentlyContinue
if ($existingRun.Ada -or $existingRun.YESDEV -or $existingRun.FalseLight) {
    throw 'Runner already has a product startup value.'
}

New-Item -ItemType Directory -Path $legacy, $legacyProfile, $legacyCache, $profile | Out-Null
if (!(Test-Path -LiteralPath $runKey)) { New-Item -Path $runKey | Out-Null }
New-Item -Path $originalKey -Force | Out-Null
New-ItemProperty -LiteralPath $runKey -Name Ada -Value '"C:\Legacy\ada.exe"' | Out-Null
New-ItemProperty -LiteralPath $runKey -Name YESDEV -Value '"C:\Legacy\yesdev.exe"' | Out-Null
New-ItemProperty -LiteralPath $originalKey -Name DisplayName -Value 'Ada' | Out-Null
Copy-Item -LiteralPath $AdaExecutable -Destination (Join-Path $legacy 'ada.exe')
$fixture = @('updates=0', 'mascot=0', 'disabled=clipboard,weather,football,notifications,privacy,media,games')
Set-Content -LiteralPath (Join-Path $legacyProfile 'settings.txt') -Value $fixture
Set-Content -LiteralPath (Join-Path $legacyCache 'cache.txt') -Value 'Original Ada cache fixture'
Set-Content -LiteralPath (Join-Path $profile 'settings.txt') -Value ($fixture + '# FalseLight upgrade fixture')
$profileHash = (Get-FileHash -LiteralPath (Join-Path $profile 'settings.txt')).Hash

Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class InstallerWindows {
    [DllImport("user32", CharSet=CharSet.Unicode)]
    private static extern IntPtr FindWindow(string type, IntPtr title);
    public static IntPtr FindWindowByClass(string type) => FindWindow(type, IntPtr.Zero);
    [DllImport("user32")] public static extern uint GetWindowThreadProcessId(IntPtr window, out uint pid);
    [DllImport("user32")] public static extern bool PostMessage(IntPtr window, uint message, IntPtr w, IntPtr l);
    [DllImport("user32")] public static extern bool PostThreadMessage(uint thread, uint message, IntPtr w, IntPtr l);
}
'@

function Get-AppWindow($process, $className) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    do {
        if ($process.HasExited) { throw "$className ended during startup ($($process.ExitCode))." }
        $window = [InstallerWindows]::FindWindowByClass($className)
        [uint32]$windowPid = 0
        if ($window -ne [IntPtr]::Zero) { [void][InstallerWindows]::GetWindowThreadProcessId($window, [ref]$windowPid) }
        if ($windowPid -eq $process.Id) { return $window }
        Start-Sleep -Milliseconds 50
    } while ($clock.Elapsed.TotalSeconds -lt 15)
    throw "No $className window for PID $($process.Id)."
}

function Assert-FalseLightExit {
    param($Process, $Window)
    if (![InstallerWindows]::PostMessage($Window, 0x10, [IntPtr]::Zero, [IntPtr]::Zero) -or
        !$Process.WaitForExit(10000) -or $Process.ExitCode -ne 0) {
        throw 'Installed FalseLight did not shut down cleanly.'
    }
}

function Assert-Profile {
    if ((Get-FileHash -LiteralPath (Join-Path $profile 'settings.txt')).Hash -ne $profileHash) {
        throw 'FalseLight settings were changed.'
    }
}

$before = @((Join-Path $legacy 'ada.exe'), (Join-Path $legacyProfile 'settings.txt'),
            (Join-Path $legacyCache 'cache.txt')) | Get-FileHash

function Assert-Legacy {
    foreach ($file in $before) {
        if ((Get-FileHash -LiteralPath $file.Path).Hash -ne $file.Hash) {
            throw "Original Ada fixture changed at $($file.Path)"
        }
    }
    $values = Get-ItemProperty -LiteralPath $runKey
    if ($values.Ada -cne '"C:\Legacy\ada.exe"' -or $values.YESDEV -cne '"C:\Legacy\yesdev.exe"') {
        throw 'Original startup configuration changed.'
    }
    if ((Get-ItemPropertyValue -LiteralPath $originalKey -Name DisplayName) -cne 'Ada') {
        throw 'Original uninstall entry changed.'
    }
}

function Invoke-Setup($path, $arguments) {
    $exe = (Resolve-Path -LiteralPath $path).Path
    $process = Start-Process -FilePath $exe -ArgumentList $arguments -WindowStyle Hidden -PassThru -Wait
    $process.ExitCode
}

$options = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART'
if ((Invoke-Setup $Installer ('{0} /DIR="{1}"' -f $options, $legacy)) -eq 0) {
    throw 'Setup accepted the original Ada directory.'
}
Assert-Legacy
if ((Invoke-Setup $Installer "$options /TASKS=startup,desktopicon") -ne 0) { throw 'Fresh install failed.' }
if ((Get-ItemPropertyValue -LiteralPath $runKey -Name FalseLight) -cne ('"{0}\FalseLight.exe"' -f $directory)) {
    throw 'Startup value does not point to the installed FalseLight executable.'
}
foreach ($name in 'FalseLight.exe', 'LICENSE', 'NOTICE') {
    if (!(Test-Path -LiteralPath (Join-Path $directory $name))) { throw "Missing installed $name" }
}
$desktopLink = Join-Path ([Environment]::GetFolderPath('DesktopDirectory')) 'FalseLight.lnk'
$startLink = Join-Path ([Environment]::GetFolderPath('Programs')) 'FalseLight.lnk'
if (!(Test-Path -LiteralPath $desktopLink) -or !(Test-Path -LiteralPath $startLink)) {
    throw 'FalseLight shortcuts were not created.'
}
$beforeVersion = Get-ItemPropertyValue -LiteralPath $forkKey -Name DisplayVersion
$shell = New-Object -ComObject WScript.Shell
foreach ($link in $desktopLink, $startLink) {
    if ($shell.CreateShortcut($link).TargetPath -cne (Join-Path $directory 'FalseLight.exe')) {
        throw "Incorrect shortcut target: $link"
    }
}
Assert-Legacy
$adaProcess = Start-Process -FilePath (Join-Path $legacy 'ada.exe') -PassThru
$adaWindow = Get-AppWindow $adaProcess 'AdaNotch'
$oldProcess = Start-Process -FilePath (Join-Path $directory 'FalseLight.exe') -PassThru
$oldWindow = Get-AppWindow $oldProcess 'FalseLightNotch'
Assert-FalseLightExit $oldProcess $oldWindow
if ($adaProcess.HasExited) { throw 'Ada exited while the apps were running side by side.' }
if ((Invoke-Setup $UpgradeInstaller "$options /TASKS=desktopicon") -ne 0) { throw 'Upgrade failed.' }
$afterVersion = Get-ItemPropertyValue -LiteralPath $forkKey -Name DisplayVersion
if ([version]$afterVersion -le [version]$beforeVersion) { throw 'Upgrade did not advance the installed version.' }
if ((Get-ItemProperty -LiteralPath $runKey).FalseLight) { throw 'Upgrade retained the declined startup entry.' }
Assert-Profile
Assert-Legacy
$newProcess = Start-Process -FilePath (Join-Path $directory 'FalseLight.exe') -PassThru
$newWindow = Get-AppWindow $newProcess 'FalseLightNotch'
Assert-FalseLightExit $newProcess $newWindow
$uninstaller = Get-ChildItem -LiteralPath $directory -Filter 'unins*.exe' | Select-Object -First 1
if (!$uninstaller -or (Invoke-Setup $uninstaller.FullName $options) -ne 0) { throw 'Uninstall failed.' }
if ((Test-Path -LiteralPath (Join-Path $directory 'FalseLight.exe')) -or
    (Test-Path -LiteralPath $forkKey) -or (Test-Path -LiteralPath $desktopLink) -or
    (Test-Path -LiteralPath $startLink)) { throw 'FalseLight was not removed.' }
Assert-Profile
if (Get-Process FalseLight -ErrorAction SilentlyContinue) { throw 'FalseLight process survived uninstallation.' }
if ($adaProcess.HasExited) { throw 'Ada did not survive the FalseLight installer lifecycle.' }
Assert-Legacy
if ((Invoke-Setup $UpgradeInstaller "$options /TASKS=startup,desktopicon") -ne 0) {
    throw 'Fresh installation of the current version failed.'
}
if ((Get-ItemPropertyValue -LiteralPath $forkKey -Name DisplayVersion) -cne $afterVersion) {
    throw 'Fresh current installation has the wrong product version.'
}
$freshUninstaller = Get-ChildItem -LiteralPath $directory -Filter 'unins*.exe' | Select-Object -First 1
if (!$freshUninstaller -or (Invoke-Setup $freshUninstaller.FullName $options) -ne 0) {
    throw 'Fresh current installation did not uninstall.'
}
if ((Get-ItemProperty -LiteralPath $runKey).FalseLight -or (Test-Path -LiteralPath $forkKey)) {
    throw 'Fresh current uninstall left registry entries.'
}
Assert-Profile
Assert-Legacy
[uint32]$adaPid = 0
$adaThread = [InstallerWindows]::GetWindowThreadProcessId($adaWindow, [ref]$adaPid)
if ($adaPid -eq $adaProcess.Id) {
    [void][InstallerWindows]::PostThreadMessage($adaThread, 0x12, [IntPtr]::Zero, [IntPtr]::Zero)
}
Write-Host 'FalseLight install, upgrade, startup, and uninstall isolation passed.'
