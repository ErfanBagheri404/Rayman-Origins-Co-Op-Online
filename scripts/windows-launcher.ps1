#requires -Version 5.1
<#
Rayman Origins Online Co-Op - Windows setup and launch wizard.
Run it through Rayman-Co-Op.bat (double-click), or call this file with one of:
  install | play | check | restore | guide | help
Use -Yes to accept detected/default answers and -NoPause to skip end pauses.
#>
param(
    [Parameter(Position = 0)]
    [string]$Command = "",

    [switch]$Yes,
    [switch]$NoPause,
    [switch]$Help,
    [string]$Target = ""
)

$ErrorActionPreference = 'Continue'
$env:WSL_UTF8 = '1'
try {
    [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
    $OutputEncoding = New-Object System.Text.UTF8Encoding($false)
} catch { }

$script:NoPause = [bool]$NoPause
$script:AutoYes = [bool]$Yes
$script:BaseCommit = '296644e2de4a58687b5b5b9c3d554c3dd71265ca'
$script:ScriptRoot = $PSScriptRoot
$script:RepoRoot = Split-Path -Parent $PSScriptRoot
$script:TargetOverride = $Target
$script:SettingsDir = Join-Path $env:LOCALAPPDATA 'RaymanCoOp'
if ([string]::IsNullOrWhiteSpace($env:LOCALAPPDATA)) {
    $script:SettingsDir = Join-Path $env:APPDATA 'RaymanCoOp'
}
$script:SettingsPath = Join-Path $script:SettingsDir 'settings.json'

# ------------------------------------------------------------------ modules
# The wizard is split into small files so each stays easy to read (<= 700 lines).
# Everything below is dot-sourced from this folder; keep the release folder together.

$script:RequiredModules = @(
    'wizard-banner.ps1',
    'wizard-wsl-installer.ps1',
    'wizard-common.ps1',
    'wizard-game.ps1',
    'wizard-setup.ps1',
    'wizard-actions.ps1'
)
foreach ($module in $script:RequiredModules) {
    $modulePath = Join-Path $PSScriptRoot $module
    if (-not (Test-Path -LiteralPath $modulePath)) {
        Write-Host '' -ForegroundColor Red
        Write-Host ("  [ERROR] " + $module + " was not found next to windows-launcher.ps1.") -ForegroundColor Red
        Write-Host '  Keep the extracted release folder together and try again.' -ForegroundColor Red
        Write-Host '' -ForegroundColor Red
        exit 1
    }
    . $modulePath
}

# ---------------------------------------------------------- welcome banner
# Printed for every run: command line, interactive menu, and error recovery.
Write-Banner

# ---------------------------------------------------------------- Entry point

$cmd = ''
if ($Command) { $cmd = $Command.Trim().ToLowerInvariant() }

if ($Help -or $cmd -eq 'help' -or $cmd -eq '/?' -or $cmd -eq '-h' -or $cmd -eq '--help') {
    Show-Usage
    exit 0
}

if ($cmd -eq '' -or $cmd -eq 'menu') {
    $initial = Load-Config
    if (-not $initial) {
        Write-Welcome
        try {
            $ok = Do-Install
            if ($ok) {
                $cfg = Load-Config
                if ($cfg) {
                    $st = Get-Status $cfg
                    if ($st.TARGET_OK -eq '1' -and $st.PATCH -eq 'installed' -and ($st.BINARY -eq '1' -or (Get-NativeExeStatus $cfg))) {
                        Write-Host ""
                        if (Confirm-Question 'Launch the game now?' $true) {
                            try { [void](Do-Play) } catch { Write-Host ""; Write-Err $_.Exception.Message }
                        }
                    }
                }
            }
        } catch {
            Write-Host ""
            Write-Err $_.Exception.Message
        }
        Pause-ForUser
    }
    try {
        Show-Menu
    } catch {
        Write-Host ""
        Write-Err $_.Exception.Message
        Pause-ForUser
        exit 1
    }
    exit 0
}

$result = $false
try {
    switch ($cmd) {
        'install' { $result = Do-Install }
        'setup' { $result = Do-Install }
        'play' { $result = Do-Play }
        'check' { $result = Do-Check }
        'restore' { $result = Do-Restore }
        'guide' { $result = Do-Guide }
        default {
            Write-Err ("Unknown command: " + $Command)
            Show-Usage
            exit 2
        }
    }
} catch {
    Write-Host ""
    Write-Err $_.Exception.Message
    Pause-ForUser
    exit 1
}

Pause-ForUser
if ($result) { exit 0 }
exit 1
