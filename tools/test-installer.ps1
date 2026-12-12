# Run on a disposable Windows runner. Creates a mock legacy installation.
param(
    [Parameter(Mandatory)][string]$Installer,
    [Parameter(Mandatory)][string]$UpgradeInstaller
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
Set-Content -LiteralPath (Join-Path $legacy 'ada.exe') -Value 'Original Ada executable fixture'
Set-Content -LiteralPath (Join-Path $legacyProfile 'settings.txt') -Value 'Original Ada profile fixture'
Set-Content -LiteralPath (Join-Path $legacyCache 'cache.txt') -Value 'Original Ada cache fixture'
Set-Content -LiteralPath (Join-Path $profile 'settings.txt') -Value 'FalseLight user data fixture'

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
Assert-Legacy
if ((Invoke-Setup $UpgradeInstaller "$options /TASKS=desktopicon") -ne 0) { throw 'Upgrade failed.' }
$afterVersion = Get-ItemPropertyValue -LiteralPath $forkKey -Name DisplayVersion
if ([version]$afterVersion -le [version]$beforeVersion) { throw 'Upgrade did not advance the installed version.' }
if ((Get-ItemProperty -LiteralPath $runKey).FalseLight) { throw 'Upgrade retained the declined startup entry.' }
Assert-Legacy
$uninstaller = Get-ChildItem -LiteralPath $directory -Filter 'unins*.exe' | Select-Object -First 1
if (!$uninstaller -or (Invoke-Setup $uninstaller.FullName $options) -ne 0) { throw 'Uninstall failed.' }
if ((Test-Path -LiteralPath (Join-Path $directory 'FalseLight.exe')) -or
    (Test-Path -LiteralPath $forkKey) -or (Test-Path -LiteralPath $desktopLink) -or
    (Test-Path -LiteralPath $startLink)) { throw 'FalseLight was not removed.' }
if ((Get-Content -LiteralPath (Join-Path $profile 'settings.txt') -Raw).Trim() -cne 'FalseLight user data fixture') {
    throw 'Uninstall changed the FalseLight profile.'
}
Assert-Legacy
Write-Host 'FalseLight install, upgrade, startup, and uninstall isolation passed.'
