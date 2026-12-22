##############################################################################
# wizard-wsl-installer.ps1 - WSL installer (fresh-PC setup)
# Installs the official WSL2 + Ubuntu feature when the machine has none yet.
# Dot-sourced by windows-launcher.ps1; do not run this file directly.
##############################################################################

function Install-WslUbuntu {
    $wsl = Get-Command wsl.exe -ErrorAction SilentlyContinue
    if (-not $wsl) {
        throw "wsl.exe was not found, so nothing can run yet. Why: this mod builds the game inside Windows Subsystem for Linux. Fix: run 'wsl --install -d Ubuntu' from an Administrator terminal, restart Windows, then run this wizard again."
    }
    Write-Host ""
    Write-Warn 'Fresh-PC step: WSL2 + Ubuntu are not installed on this machine.'
    Write-Info 'What this does: runs Microsoft''s official installer (wsl --install -d Ubuntu) to add the WSL2'
    Write-Info 'Windows feature and the Ubuntu distribution.'
    Write-Info 'Why it is needed: the build, the patches and the game all run inside Ubuntu, not in Windows.'
    Write-Info 'What to expect: a Windows Administrator permission prompt, and possibly a request to restart.'
    Write-Info 'If a restart happens: restart Windows and double-click Rayman-Co-Op.bat again; setup resumes here.'
    if (-not (Confirm-Question 'Install WSL2 and Ubuntu now? (nothing else can run without them)' $true)) {
        throw 'WSL2 and Ubuntu are required, so setup stopped here. Fix: run wsl --install -d Ubuntu in an Administrator terminal, restart Windows, then run this wizard again - first-time setup will resume at this step.'
    }
    Write-Info 'Starting: wsl --install -d Ubuntu --no-launch (approve the Windows Administrator prompt)'
    try {
        $proc = Start-Process -FilePath $wsl.Source -ArgumentList @('--install', '-d', 'Ubuntu', '--no-launch') -Verb RunAs -Wait -PassThru -ErrorAction Stop
    } catch {
        throw ("The Windows Administrator prompt could not be opened: " + $_.Exception.Message + ". Fix: run 'wsl --install -d Ubuntu' yourself from an Administrator terminal, restart Windows if it asks, then run this wizard again.")
    }
    if ($proc.ExitCode -ne 0) {
        throw ("WSL/Ubuntu installation did not complete (exit code {0}). Why: the Microsoft installer reported a problem. Fix: run 'wsl --install -d Ubuntu' from an Administrator terminal, read its message, restart Windows if asked, then run this wizard again." -f $proc.ExitCode)
    }
    Write-Ok 'The WSL installer finished. If Windows asked for a restart, do it before continuing.'
}
