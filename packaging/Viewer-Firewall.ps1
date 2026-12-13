function Set-ViewerFirewallRule {
    param([string]$ProgramPath)

    $administrator = [Security.Principal.WindowsBuiltInRole]::Administrator
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    $changeRule = {
        param([string]$ProgramPath)
        $ErrorActionPreference = 'Stop'
        $netsh = Join-Path $env:SystemRoot 'System32\netsh.exe'
        if (Get-NetFirewallRule -DisplayName 'Osplay Viewer' -ErrorAction SilentlyContinue) {
            & $netsh advfirewall firewall delete rule 'name=Osplay Viewer' | Out-Host
            if ($LASTEXITCODE -ne 0) { throw 'Could not remove the Osplay Viewer firewall rule.' }
        }
        if ($ProgramPath) {
            $arguments = @('name=Osplay Viewer', 'dir=in', 'action=allow', 'enable=yes', 'profile=private',
                'remoteip=localsubnet', "program=$ProgramPath")
            & $netsh advfirewall firewall add rule @arguments | Out-Host
            if ($LASTEXITCODE -ne 0) { throw 'Could not add the Osplay Viewer firewall rule.' }
        }
    }

    if ($principal.IsInRole($administrator)) {
        & $changeRule $ProgramPath
        return
    }

    # Pass only the firewall command and its path to the elevated process.
    $escapedPath = $ProgramPath.Replace("'", "''")
    $command = "& { $changeRule } '$escapedPath'"
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
    $powershell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $options = @{
        FilePath = $powershell
        Verb = 'RunAs'
        PassThru = $true
        Wait = $true
        ArgumentList = @('-NoProfile', '-NonInteractive', '-EncodedCommand', $encoded)
    }
    $process = Start-Process @options
    if ($process.ExitCode -ne 0) { throw 'Could not update the Osplay Viewer firewall rule.' }
}
