$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Viewer-Firewall.ps1')

$windows = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
if ([int]$windows.CurrentBuildNumber -lt 19045) {
    throw 'Osplay Viewer needs Windows 10 version 22H2 (build 19045) or newer.'
}
if (Test-Path -LiteralPath (Join-Path $env:ProgramFiles 'Osplay\Osplay.exe')) {
    throw 'Osplay is already installed in Program Files. Remove that installation before continuing.'
}
if (Get-Process -Name Osplay -ErrorAction SilentlyContinue) {
    throw 'Quit Osplay from its notification-area icon, then run Install-Viewer again.'
}

$source = Join-Path $PSScriptRoot 'Osplay'
foreach ($file in @('Osplay.exe', 'OsplayEngine.dll')) {
    if (-not (Test-Path -LiteralPath (Join-Path $source $file) -PathType Leaf)) {
        throw "The package is missing $file. Extract the entire viewer ZIP before installing."
    }
}
$licenses = Join-Path $PSScriptRoot 'Licenses'
if (-not (Test-Path -LiteralPath $licenses -PathType Container)) {
    throw 'The package is missing the license notices. Extract the entire viewer ZIP before installing.'
}

$install = Join-Path $env:LOCALAPPDATA 'Programs\OsplayViewer'
$exe = Join-Path $install 'Osplay.exe'
$null = New-Item -ItemType Directory -Path $install -Force
Get-ChildItem -LiteralPath $source -Force | Copy-Item -Destination $install -Recurse -Force
Copy-Item -LiteralPath $licenses -Destination $install -Recurse -Force
Get-ChildItem -LiteralPath $install -Recurse -File -Force | Unblock-File
Set-ViewerFirewallRule -ProgramPath $exe

$gpuKey = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
$null = New-Item -Path $gpuKey -Force
$null = New-ItemProperty -LiteralPath $gpuKey -Name $exe -PropertyType String -Value 'GpuPreference=1;' -Force

$programs = [Environment]::GetFolderPath('Programs')
$null = New-Item -ItemType Directory -Path $programs -Force
$shell = New-Object -ComObject WScript.Shell
$shortcut = $shell.CreateShortcut((Join-Path $programs 'Osplay Viewer.lnk'))
$shortcut.TargetPath = $exe
$shortcut.WorkingDirectory = $install
$shortcut.Save()

Write-Host 'Installed Osplay Viewer for this account with a firewall rule and a power-saving GPU preference.'
Write-Host 'Open Osplay Viewer from Start and choose Use as display.'
