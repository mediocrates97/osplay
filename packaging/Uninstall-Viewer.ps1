param([switch]$Purge)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Viewer-Firewall.ps1')

if (Get-Process -Name Osplay -ErrorAction SilentlyContinue) {
    throw 'Quit Osplay from its notification-area icon, then run Uninstall-Viewer again.'
}

Set-ViewerFirewallRule -ProgramPath ''

$install = Join-Path $env:LOCALAPPDATA 'Programs\OsplayViewer'
$exe = Join-Path $install 'Osplay.exe'
$gpuKey = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
if (Test-Path -LiteralPath $gpuKey) {
    $preferences = Get-Item -LiteralPath $gpuKey
    if ($preferences.GetValueNames() -contains $exe) {
        Remove-ItemProperty -LiteralPath $gpuKey -Name $exe
    }
}

$programs = [Environment]::GetFolderPath('Programs')
$shortcut = Join-Path $programs 'Osplay Viewer.lnk'
if (Test-Path -LiteralPath $shortcut) { Remove-Item -LiteralPath $shortcut }
if (Test-Path -LiteralPath $install) { Remove-Item -LiteralPath $install -Recurse -Force }

Write-Host 'Removed Osplay Viewer, its firewall rule, GPU preference, and Start menu shortcut.'
if ($Purge) {
    $profileFolder = Join-Path $env:APPDATA 'Osplay'
    if (Test-Path -LiteralPath $profileFolder) { Remove-Item -LiteralPath $profileFolder -Recurse -Force }
    Write-Host 'Removed Osplay settings and pairings for this account.'
} else {
    Write-Host 'Kept Osplay settings and pairings for this account.'
}
