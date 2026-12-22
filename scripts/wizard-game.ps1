##############################################################################
# wizard-game.ps1 - locate a Rayman Origins PC install and pick the game folder
# Dot-sourced by windows-launcher.ps1; do not run this file directly.
##############################################################################

function Get-RegistryPath {
    param([string]$KeyPath, [string]$ValueName)
    try {
        if (-not (Test-Path -LiteralPath $KeyPath)) { return $null }
        $item = Get-ItemProperty -LiteralPath $KeyPath -ErrorAction Stop
        $prop = $item.PSObject.Properties[$ValueName]
        if ($prop -and $prop.Value) { return [string]$prop.Value }
    } catch { }
    return $null
}

function Find-GameFolder {
    $candidates = New-Object 'System.Collections.Generic.List[string]'

    $steamRoots = @()
    if (${env:ProgramFiles(x86)}) { $steamRoots += (Join-Path ${env:ProgramFiles(x86)} 'Steam') }
    if ($env:ProgramFiles) { $steamRoots += (Join-Path $env:ProgramFiles 'Steam') }
    $steamRoots += 'C:\Steam'
    foreach ($sr in ($steamRoots | Select-Object -Unique)) {
        $candidates.Add((Join-Path $sr 'steamapps\common\Rayman Origins'))
        $vdf = Join-Path $sr 'steamapps\libraryfolders.vdf'
        if (Test-Path -LiteralPath $vdf) {
            try {
                $text = Get-Content -LiteralPath $vdf -Raw -Encoding UTF8
                foreach ($m in [regex]::Matches($text, '"path"\s+"([^"]+)"')) {
                    $lib = $m.Groups[1].Value.Replace('\\', '\')
                    $candidates.Add((Join-Path $lib 'steamapps\common\Rayman Origins'))
                }
            } catch { }
        }
    }

    foreach ($k in @(
            'HKLM:\SOFTWARE\WOW6432Node\GOG.com\Games\1207659234',
            'HKLM:\SOFTWARE\GOG.com\Games\1207659234')) {
        $path = Get-RegistryPath $k 'path'
        if ($path) { $candidates.Add($path) }
    }

    $drives = @('C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M', 'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z')
    foreach ($d in $drives) {
        $root = $d + ':\'
        $candidates.Add(($root + 'Rayman Origins'))
        $candidates.Add(($root + 'GOG Games\Rayman Origins'))
        $candidates.Add(($root + 'Games\Rayman Origins'))
        $candidates.Add(($root + 'GOG\Rayman Origins'))
        $candidates.Add(($root + 'Program Files (x86)\GOG Games\Rayman Origins'))
        $candidates.Add(($root + 'Program Files\GOG Games\Rayman Origins'))
    }

    $seen = @{}
    foreach ($c in $candidates) {
        if (-not $c) { continue }
        $key = $c.ToLowerInvariant()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        if (Test-GameFolder $c) { return $c }
    }
    return $null
}

function Select-GameFolder {
    param($Config)
    if (Test-GameFolder $Config.GameFolder) { return $Config.GameFolder }

    if ($Config.GameFolder) {
        Write-Warn ("Saved game folder is no longer valid: " + $Config.GameFolder)
    }

    $detected = Find-GameFolder
    if ($detected) {
        Write-Host ""
        Write-Ok ("Detected a Rayman Origins PC install: " + $detected)
        Write-Info 'Why it was detected: Steam libraries, GOG registry entries and common drive folders are checked automatically.'
        if (Confirm-Question 'Use this game folder?' $true) { return $detected }
    } else {
        Write-Host ""
        Write-Info 'Could not find a Rayman Origins PC install automatically.'
    }

    Write-Info 'Why the wizard needs it: the build pipeline reads the game files from this folder, and Play passes it to the runtime.'
    Write-Info "Enter the folder that contains 'Rayman Origins.exe' and 'GameData'."
    Write-Info 'You can drag the folder from Explorer into this window to paste its path.'
    while ($true) {
        $ans = Read-Input 'Game folder (leave blank to cancel):'
        $p = Clean-PathInput $ans
        if (-not $p) { return $null }
        if (Test-GameFolder $p) { return $p }
        Write-Warn ("Not a Rayman Origins PC folder (need Rayman Origins.exe and GameData): " + $p)
        Write-Info 'Why: the folder must be the install root, not the GameData subfolder or a shortcut.'
    }
}
