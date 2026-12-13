$ErrorActionPreference = 'Stop'

function Protect-LogLine {
    param([string]$Line)

    # The log can contain arbitrary peer names and exception text. Keep only known
    # message formats with fixed words and numeric fields in the shareable report.
    if ($Line -notmatch '^(?<prefix>\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{7}\+00:00 (?:Debug|Info|Warning|Error) )(?<body>.*)$') {
        return '<redacted log line>'
    }
    $prefix = $Matches.prefix
    $body = $Matches.body
    $safeMessages = @(
        'Session (?:connecting|handshaking|awaiting pairing|negotiating|streaming|paused|closed)(?: \(error \d+\))?'
        'Session failed with error \d+'
        'Peer reported error \d+'
        'Stream \d+: \d+x\d+ at \d+ Hz, \d+ kbps'
        'Stream \d+: \d+ fps, \d+ kbps, loss \d+\.\d+%, rtt \d+ ms; total dropped \d+, resent \d+, nacks \d+, keyframe requests \d+'
        'Stream \d+ stopped: (?:DecoderUnavailable|PresentationFailed|19|20)'
        'The engine ended the session: (?:Ok|UnsupportedVersion|TimedOut|ConnectionClosed|NotTrusted|PairingRejected|PeerBusy|Network|PeerSleeping|\d+)'
        'An offered monitor changed its mode; connecting again'
        'Audio stopped'
        'Audio: Opus \d+ channels, \d+ ms frames, \d+ kbps'
        'Audio: \d+ kbps, reserve \d+/\d+ ms; total concealed \d+, late \d+, underruns \d+'
        'Audio output: \d+ channels, \d+ frame buffer'
    )
    if ($body -cmatch ('\A(?:' + ($safeMessages -join '|') + ')\z')) {
        return "$prefix$body"
    }
    return "$prefix<redacted message>"
}

$system = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$report = @(
    "Windows edition: $($system.ProductName)"
    "Windows version: $($system.DisplayVersion)"
    "Windows build: $($system.CurrentBuildNumber).$($system.UBR)"
    ''
    'Video controllers:'
)
foreach ($gpu in Get-CimInstance -ClassName Win32_VideoController) {
    $mode = 'inactive or unavailable'
    if ($gpu.CurrentHorizontalResolution -and $gpu.CurrentVerticalResolution) {
        $mode = "$($gpu.CurrentHorizontalResolution)x$($gpu.CurrentVerticalResolution)"
        if ($gpu.CurrentRefreshRate) { $mode += " at $($gpu.CurrentRefreshRate) Hz" }
    }
    $report += "$($gpu.Name), driver $($gpu.DriverVersion), $mode"
}

$scale = 'unavailable (run from the HP desktop)'
try {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class OsplayDisplayScale
{
    [DllImport("user32.dll")]
    public static extern IntPtr MonitorFromWindow(IntPtr window, uint flags);
    [DllImport("shcore.dll")]
    public static extern int GetScaleFactorForMonitor(IntPtr monitor, out int scale);
}
'@
    if ([Environment]::UserInteractive) {
        $monitor = [OsplayDisplayScale]::MonitorFromWindow([IntPtr]::Zero, 1)
        $percent = 0
        if ([OsplayDisplayScale]::GetScaleFactorForMonitor($monitor, [ref]$percent) -eq 0) {
            $scale = "$percent%"
        }
    }
} catch {
    # Keep the remaining checks available when the desktop cannot be queried.
}
$report += "Primary display scale: $scale"

# Select only numeric fields. Never write netsh's raw output, which includes the SSID and BSSID.
$wifi = (& "$env:SystemRoot\System32\netsh.exe" wlan show interfaces 2>$null) -join [Environment]::NewLine
$band = 'unavailable'
if ($wifi -match '(?mi)^\s*Band\s*:\s*(2\.4|5|6)\s*GHz\s*$') {
    $band = "$($Matches[1]) GHz"
} elseif ($wifi -match '(?mi)^\s*Channel\s*:\s*(\d+)\s*$') {
    $channel = [int]$Matches[1]
    if ($channel -in 1..14) { $band = '2.4 GHz' }
    if ($channel -ge 32 -and $channel -le 177) { $band = '5 GHz' }
}
$report += "Wi-Fi band: $band"
foreach ($direction in @('Receive', 'Transmit')) {
    $rate = 'unavailable'
    if ($wifi -match "(?mi)^\s*$direction rate \(Mbps\)\s*:\s*([0-9]+(?:[.,][0-9]+)?)\s*$") {
        $rate = "$($Matches[1]) Mbps"
    }
    $report += "Wi-Fi $direction rate: $rate"
}

$exe = Join-Path $env:LOCALAPPDATA 'Programs\OsplayViewer\Osplay.exe'
$firewall = 'unavailable'
try {
    # Reading the persistent local rule from the registry avoids an elevation prompt.
    $rules = Get-Item -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\FirewallRules'
    $matchingRule = foreach ($name in $rules.GetValueNames()) {
        $fields = $rules.GetValue($name) -split '\|'
        if ($fields -contains 'Name=Osplay Viewer' -and $fields -contains 'Active=TRUE' -and
            $fields -contains 'Dir=In' -and $fields -contains 'Action=Allow' -and $fields -contains "App=$exe") {
            $true
        }
    }
    $firewall = if ($matchingRule) { 'present and enabled for the installed viewer' } else { 'missing or mismatched' }
} catch {
    # Some Windows policies restrict access to the firewall registry key.
}
$report += "Osplay Viewer firewall rule: $firewall"

$gpuKey = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
$gpuPreference = $null
if (Test-Path -LiteralPath $gpuKey) {
    $gpuPreference = (Get-Item -LiteralPath $gpuKey).GetValue($exe)
}
$gpuStatus = if ($gpuPreference -match '(?:^|;)GpuPreference=1(?:;|$)') { 'present (power saving)' } else { 'missing or different' }
$report += "Installed viewer GPU preference: $gpuStatus"

$report += '', 'Osplay log (up to 400 lines, names and addresses removed):'
$log = Join-Path $env:LOCALAPPDATA 'Osplay\logs\osplay.log'
if (Test-Path -LiteralPath $log -PathType Leaf) {
    $report += Get-Content -LiteralPath $log -Tail 400 -Encoding UTF8 | ForEach-Object { Protect-LogLine $_ }
} else {
    $report += '(no log yet)'
}

$desktop = [Environment]::GetFolderPath('DesktopDirectory')
$output = Join-Path $desktop 'osplay-hp-diagnostics.txt'
Set-Content -LiteralPath $output -Value $report -Encoding UTF8
Write-Host 'Saved osplay-hp-diagnostics.txt to your Desktop.'
