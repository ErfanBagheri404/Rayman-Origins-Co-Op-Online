##############################################################################
# wizard-common.ps1 - shared helpers: UI, settings, WSL calls, status, game folder
# Functions every wizard action relies on.
# Dot-sourced by windows-launcher.ps1; do not run this file directly.
##############################################################################

function Write-Step {
    param([int]$Number, [int]$Total, [string]$Text)
    Write-Host ""
    Write-Host ("  [{0}/{1}] {2}" -f $Number, $Total, $Text) -ForegroundColor Cyan
}

function Write-Ok {
    param([string]$Text)
    Write-Host ("  [OK] " + $Text) -ForegroundColor Green
}

function Write-Info {
    param([string]$Text)
    Write-Host ("  " + $Text) -ForegroundColor Gray
}

function Write-Warn {
    param([string]$Text)
    Write-Host ("  [WARN] " + $Text) -ForegroundColor Yellow
}

function Write-Err {
    param([string]$Text)
    Write-Host ("  [ERROR] " + $Text) -ForegroundColor Red
}

function Write-Row {
    param([string]$Label, [string]$Value, [string]$Color = 'Gray')
    Write-Host ("  {0,-21}: " -f $Label) -NoNewline -ForegroundColor DarkGray
    Write-Host $Value -ForegroundColor $Color
}

function Pause-ForUser {
    if ($script:NoPause) { return }
    Write-Host ""
    [void](Read-Host "  Press Enter to continue")
}

function Read-Input {
    param([string]$Prompt)
    Write-Host ("  " + $Prompt) -NoNewline -ForegroundColor White
    $answer = Read-Host
    if ($null -eq $answer) { return '' }
    return $answer.Trim()
}

function Confirm-Question {
    param([string]$Question, [bool]$DefaultYes = $true)
    if ($script:AutoYes) { return $DefaultYes }
    $suffix = '[Y/n]'
    if (-not $DefaultYes) { $suffix = '[y/N]' }
    while ($true) {
        Write-Host ""
        Write-Host ("  {0} {1}: " -f $Question, $suffix) -NoNewline -ForegroundColor White
        $a = Read-Host
        if ($null -eq $a) { $a = '' }
        $a = $a.Trim()
        if ($a -eq '') { return $DefaultYes }
        if ($a -match '^(y|yes)$') { return $true }
        if ($a -match '^(n|no)$') { return $false }
        Write-Warn 'Please answer y or n.'
    }
}

function Clean-PathInput {
    param([string]$Value)
    if ($null -eq $Value) { return '' }
    $p = $Value.Trim()
    $quoteDouble = [char]34
    $quoteSingle = [char]39
    while ($p.Length -gt 0 -and ($p[0] -eq $quoteDouble -or $p[0] -eq $quoteSingle)) {
        $p = $p.Substring(1)
    }
    while ($p.Length -gt 0 -and ($p[$p.Length - 1] -eq $quoteDouble -or $p[$p.Length - 1] -eq $quoteSingle)) {
        $p = $p.Substring(0, $p.Length - 1)
    }
    $p = $p.Trim()
    while ($p.Length -gt 3 -and ($p.EndsWith('\') -or $p.EndsWith('/'))) {
        $p = $p.Substring(0, $p.Length - 1)
    }
    return $p
}

function Convert-ToWslArg {
    param([string]$Path)
    if ($null -eq $Path) { return '' }
    return ($Path -replace '\\', '/')
}

function Load-Config {
    if (-not (Test-Path -LiteralPath $script:SettingsPath)) { return $null }
    try {
        $raw = Get-Content -LiteralPath $script:SettingsPath -Raw -Encoding UTF8
        $o = $raw | ConvertFrom-Json
        $distro = ''
        $wslUser = ''
        $target = ''
        $game = ''
        if ($o.Distro) { $distro = [string]$o.Distro }
        if ($o.WslUser) { $wslUser = [string]$o.WslUser }
        if ($o.Target) { $target = [string]$o.Target }
        if ($o.GameFolder) { $game = [string]$o.GameFolder }
        if (Test-PortableBundle) {
            $target = Get-RepoRoot
            $distro = ''
            $wslUser = ''
        }
        if (-not $target) { return $null }
        if (-not $distro -and -not (Test-WindowsTargetPath $target)) { return $null }
        return [pscustomobject]@{
            Distro     = $distro
            WslUser    = $wslUser
            Target     = $target
            GameFolder = $game
        }
    } catch {
        return $null
    }
}

function Save-Config {
    param($Config)
    if (-not (Test-Path -LiteralPath $script:SettingsDir)) {
        [void](New-Item -ItemType Directory -Path $script:SettingsDir -Force)
    }
    $Config | ConvertTo-Json | Set-Content -LiteralPath $script:SettingsPath -Encoding UTF8
}

function Get-RepoRoot {
    if ($script:RepoRoot) { return $script:RepoRoot }
    return (Split-Path -Parent $script:ScriptRoot)
}

function Test-PortableBundle {
    $root = Get-RepoRoot
    $marker = Join-Path $root '.ray-coop-portable'
    if (Test-Path -LiteralPath $marker -PathType Leaf) { return $true }
    $exe = Join-Path $root 'Rayman Origins Co-op.exe'
    return (Test-Path -LiteralPath $exe -PathType Leaf)
}

function Get-PortableExe {
    $exe = Join-Path (Get-RepoRoot) 'Rayman Origins Co-op.exe'
    if (Test-Path -LiteralPath $exe -PathType Leaf) { return (Resolve-Path -LiteralPath $exe).ProviderPath }
    return ''
}

function Test-WindowsTargetPath {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    return ($Path -match '^[A-Za-z]:[\\/]' -or $Path -match '^\\\\')
}

function Get-NativeExeInTarget {
    param([string]$Target)
    if ([string]::IsNullOrWhiteSpace($Target)) { return '' }
    $names = @('Rayman Origins Co-op.exe')
    if (Test-WindowsTargetPath $Target) {
        $rootExe = Join-Path $Target 'Rayman Origins Co-op.exe'
        if (Test-Path -LiteralPath $rootExe -PathType Leaf) { return (Resolve-Path -LiteralPath $rootExe).ProviderPath }
        foreach ($name in $names) {
            $p = Join-Path (Join-Path $Target 'private\\build-win') $name
            if (Test-Path -LiteralPath $p -PathType Leaf) { return (Resolve-Path -LiteralPath $p).ProviderPath }
        }
    }
    return ''
}

function Get-WslExe {
    $c = Get-Command wsl.exe -ErrorAction SilentlyContinue
    if (-not $c) {
        throw "wsl.exe was not found. Install WSL2 and Ubuntu first (Administrator terminal: wsl --install -d Ubuntu), then reboot and build the upstream PC Recomp (docs/INSTALL.md)."
    }
    return $c.Source
}

function Get-DistroList {
    $wsl = Get-WslExe
    $out = & $wsl -l -q 2>$null
    $rc = $LASTEXITCODE
    if ($rc -ne 0) {
        throw "Could not list WSL distributions (wsl -l -q exit code $rc). Open WSL once and check that WSL2 is installed."
    }
    $list = @()
    foreach ($line in @($out)) {
        $s = (("$line") -replace "`0", '').Trim()
        if ($s) { $list += $s }
    }
    return $list
}

function Invoke-WslCapture {
    param(
        [string]$Distro,
        [string]$User,
        [string[]]$WslArguments
    )
    $wsl = Get-WslExe
    $all = @('-d', $Distro)
    if ($User) { $all += @('-u', $User) }
    $all += '--'
    $all += $WslArguments
    $out = & $wsl @all 2>&1
    $rc = $LASTEXITCODE
    $lines = @()
    foreach ($o in @($out)) {
        $lines += (("$o") -replace "`0", '').TrimEnd()
    }
    return [pscustomobject]@{
        ExitCode = $rc
        Lines    = $lines
        Text     = ($lines -join "`n")
    }
}

function Invoke-WslStream {
    param(
        [string]$Distro,
        [string]$User,
        [string[]]$WslArguments
    )
    $wsl = Get-WslExe
    $all = @('-d', $Distro)
    if ($User) { $all += @('-u', $User) }
    $all += '--'
    $all += $WslArguments
    & $wsl @all | Out-Host
    return $LASTEXITCODE
}

function Get-HelperWslPath {
    param([string]$Distro, [string]$User)
    $win = Join-Path $script:ScriptRoot 'coop-wsl.sh'
    $r = Invoke-WslCapture $Distro $User @('wslpath', '-u', (Convert-ToWslArg $win))
    if ($r.ExitCode -ne 0) {
        throw "Could not reach this repository's scripts folder from WSL distro '$Distro'. Keep the extracted release folder readable from WSL (for example on C:, D:, E: or F:)."
    }
    $p = @($r.Lines | Where-Object { $_ -ne '' }) | Select-Object -First 1
    if (-not $p) { throw 'Could not convert the wizard helper path to a WSL path.' }
    return ("$p").Trim()
}

function Invoke-HelperCapture {
    param([string]$Distro, [string]$User, [string[]]$HelperArguments)
    $helper = Get-HelperWslPath $Distro $User
    return Invoke-WslCapture $Distro $User (@('bash', $helper) + $HelperArguments)
}

function Invoke-HelperStream {
    param([string]$Distro, [string]$User, [string[]]$HelperArguments)
    $helper = Get-HelperWslPath $Distro $User
    return Invoke-WslStream $Distro $User (@('bash', $helper) + $HelperArguments)
}

function Get-DefaultWslUser {
    param([string]$Distro)
    $r = Invoke-WslCapture $Distro '' @('id', '-un')
    if ($r.ExitCode -ne 0) {
        throw "Could not start WSL distro '$Distro'. Open it once from a terminal (wsl -d $Distro), finish its first-run setup, then try again. Details: $($r.Text)"
    }
    $u = @($r.Lines | Where-Object { $_ -ne '' }) | Select-Object -First 1
    if (-not $u) { throw "Could not read the default user for WSL distro '$Distro'." }
    return ("$u").Trim()
}

function Test-CheckoutAsUser {
    param([string]$Distro, [string]$User, [string]$Path)
    try {
        $helper = Get-HelperWslPath $Distro $User
        $r = Invoke-WslCapture $Distro $User @('bash', $helper, 'is-target', (Convert-ToWslArg $Path))
        if ($r.ExitCode -eq 0) {
            $p = @($r.Lines | Where-Object { $_ -ne '' }) | Select-Object -First 1
            if ($p) { return ("$p").Trim() }
        }
    } catch { }
    return $null
}

function Resolve-CheckoutForDistro {
    param([string]$Distro, [string]$DefaultUser, [string]$InputPath)
    $clean = Clean-PathInput $InputPath
    if (-not $clean) { return $null }
    $users = @($DefaultUser)
    if ($DefaultUser -ne 'root') { $users += 'root' }
    foreach ($u in $users) {
        $p = Test-CheckoutAsUser $Distro $u $clean
        if ($p) {
            return [pscustomobject]@{ Distro = $Distro; WslUser = $u; Target = $p }
        }
    }
    return $null
}

function Find-CheckoutInDistro {
    param([string]$Distro, [string]$DefaultUser)
    $users = @($DefaultUser)
    if ($DefaultUser -ne 'root') { $users += 'root' }
    foreach ($u in $users) {
        try {
            $helper = Get-HelperWslPath $Distro $u
            $r = Invoke-WslCapture $Distro $u @('bash', $helper, 'find-target')
            if ($r.ExitCode -eq 0) {
                $p = @($r.Lines | Where-Object { $_ -ne '' }) | Select-Object -First 1
                if ($p) {
                    $checked = Test-CheckoutAsUser $Distro $u $p
                    if ($checked) {
                        return [pscustomobject]@{ Distro = $Distro; WslUser = $u; Target = $checked }
                    }
                }
            }
        } catch { }
    }
    return $null
}

function Get-WindowsStatus {
    param($Config)
    # Native Windows checkout or portable release bundle: read the folder directly.
    # No WSL command is used, so this works on a clean Windows machine.
    $map = @{}
    $t = $Config.Target
    if ([string]::IsNullOrWhiteSpace($t) -or -not (Test-Path -LiteralPath $t -PathType Container)) {
        $map['TARGET_OK'] = '0'
        $map['ERROR'] = ("The Windows build folder is missing: " + $t)
        return $map
    }

    $map['TARGET_OK'] = '1'
    $map['HEAD'] = ''
    $map['BASE_OK'] = '1'
    $map['BINARY'] = '0'
    $map['OBJ'] = '0'
    $map['PLAY_WSL'] = '0'
    $map['DXVK_DEFAULT'] = '0'
    $map['DXVK_OLD'] = '0'
    $map['DZN'] = '0'

    $isPortable = $false
    try {
        $isPortable = (Test-PortableBundle -and ((Resolve-Path -LiteralPath $t).ProviderPath -eq (Resolve-Path -LiteralPath (Get-RepoRoot)).ProviderPath))
    } catch { }

    if ($isPortable) {
        $map['PATCH'] = 'installed'
    } else {
        $menu = Join-Path (Join-Path $t 'runtime\src') 'netplay_menu.c'
        $session = Join-Path (Join-Path $t 'runtime\src') 'netplay_session.c'
        $backup = Join-Path (Join-Path $t 'private') 'coop-install-backup'
        $patched = $false
        if ((Test-Path -LiteralPath $menu -PathType Leaf) -and (Test-Path -LiteralPath $session -PathType Leaf)) {
            try {
                $menuText = Get-Content -LiteralPath $menu -Raw -Encoding UTF8
                if ($menuText -match 'ONLINE CO-OP' -and $menuText -match 'CREATE ROOM') { $patched = $true }
            } catch { }
        }
        if ($patched) {
            $map['PATCH'] = 'installed'
        } elseif (Test-Path -LiteralPath (Join-Path $backup 'netplay_menu.c.orig') -PathType Leaf) {
            $map['PATCH'] = 'installed'
        } else {
            $git = Get-Command git -ErrorAction SilentlyContinue
            $gitOk = $false
            if ($git) {
                try {
                    & $git.Source -C $t rev-parse --is-inside-work-tree *> $null
                    $gitOk = ($LASTEXITCODE -eq 0)
                } catch { $gitOk = $false }
            }
            if ($gitOk) {
                $reverseOk = $true
                $forwardOk = $true
                foreach ($name in @('0001-english-online-ui.patch', '0002-netplay-session-hardening.patch')) {
                    $patch = Join-Path (Join-Path (Get-RepoRoot) 'patches') $name
                    if (-not (Test-Path -LiteralPath $patch -PathType Leaf)) { $reverseOk = $false; $forwardOk = $false; continue }
                    & $git.Source -C $t apply --reverse --check $patch *> $null
                    if ($LASTEXITCODE -ne 0) { $reverseOk = $false }
                    & $git.Source -C $t apply --check $patch *> $null
                    if ($LASTEXITCODE -ne 0) { $forwardOk = $false }
                }
                if ($reverseOk) { $map['PATCH'] = 'installed' }
                elseif ($forwardOk) { $map['PATCH'] = 'clean' }
                else { $map['PATCH'] = 'conflict' }
            } else {
                $map['PATCH'] = 'unknown'
            }
        }

        try {
            $git = Get-Command git -ErrorAction SilentlyContinue
            if ($git) {
                $head = & $git.Source -C $t rev-parse --short HEAD 2>$null
                if ($LASTEXITCODE -eq 0 -and $head) { $map['HEAD'] = ("$(@($head)[0])").Trim() }
            }
        } catch { }
    }

    $wslBin = Join-Path (Join-Path $t 'private\build') 'rayman'
    if (Test-Path -LiteralPath $wslBin -PathType Leaf) { $map['BINARY'] = '1' }
    if ((Test-Path -LiteralPath (Join-Path (Join-Path $t 'private\obj') 'x64') -PathType Container) -or
        (Test-Path -LiteralPath (Join-Path (Join-Path $t 'private\build-win') 'obj') -PathType Container) -or
        (Test-Path -LiteralPath (Join-Path (Join-Path $t 'private\obj') 'loader.o') -PathType Leaf)) {
        $map['OBJ'] = '1'
    }
    if (Get-NativeExeStatus $Config) { $map['NATIVE'] = '1' }
    return $map
}

function Get-Status {
    param($Config)
    if (-not $Config) { return @{ TARGET_OK = '0'; ERROR = 'No setup saved.' } }
    if ((Test-WindowsTargetPath $Config.Target) -and [string]::IsNullOrWhiteSpace($Config.Distro)) {
        return (Get-WindowsStatus $Config)
    }
    $map = @{}
    try {
        $r = Invoke-HelperCapture $Config.Distro $Config.WslUser @('status', (Convert-ToWslArg $Config.Target))
        foreach ($line in @($r.Lines)) {
            if ($line -match '^([A-Z0-9_]+)=(.*)$') {
                $map[$Matches[1]] = $Matches[2]
            }
        }
        if (-not $map.ContainsKey('TARGET_OK')) {
            $map['TARGET_OK'] = '0'
            $map['ERROR'] = $r.Text
        }
    } catch {
        $map['TARGET_OK'] = '0'
        $map['ERROR'] = $_.Exception.Message
    }
    return $map
}

function Test-GameFolder {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    try {
        $exe = Join-Path $Path 'Rayman Origins.exe'
        $data = Join-Path $Path 'GameData'
        return ((Test-Path -LiteralPath $exe -PathType Leaf) -and (Test-Path -LiteralPath $data -PathType Container))
    } catch {
        return $false
    }
}

function Get-NativeExeStatus {
    param($Config)
    # Supported native Windows build: preferred by Play when present. A WSL build remains
    # the fallback on machines that do not have a native executable.
    if (-not [string]::IsNullOrWhiteSpace($env:RAYMAN_NATIVE_EXE)) {
        $p = Clean-PathInput $env:RAYMAN_NATIVE_EXE
        if ($p -and (Test-Path -LiteralPath $p -PathType Leaf)) {
            return (Resolve-Path -LiteralPath $p).ProviderPath
        }
    }
    $portable = Get-PortableExe
    if ($portable) { return $portable }
    if ($Config -and $Config.Target) {
        $t = $Config.Target
        $names = @('Rayman Origins Co-op.exe')
        if ($t -match '^[A-Za-z]:[\\/]') {
            # The checkout lives on a Windows path; read it directly.
            $rootExe = Join-Path $t 'Rayman Origins Co-op.exe'
            if (Test-Path -LiteralPath $rootExe -PathType Leaf) {
                return (Resolve-Path -LiteralPath $rootExe).ProviderPath
            }
            foreach ($name in $names) {
                $p = Join-Path (Join-Path $t 'private\\build-win') $name
                if (Test-Path -LiteralPath $p -PathType Leaf) {
                    return (Resolve-Path -LiteralPath $p).ProviderPath
                }
            }
        } elseif ($Config.Distro) {
            # The checkout lives inside WSL; ask the distro whether the file exists,
            # then convert it to a Windows path that Start-Process can launch.
            foreach ($name in $names) {
                $wslPath = (Convert-ToWslArg $t).TrimEnd('/') + '/private/build-win/' + $name
                try {
                    $r = Invoke-WslCapture $Config.Distro $Config.WslUser @('test', '-f', $wslPath)
                    if ($r.ExitCode -eq 0) {
                        $c = Invoke-WslCapture $Config.Distro $Config.WslUser @('wslpath', '-w', $wslPath)
                        if ($c.ExitCode -eq 0 -and $c.Lines -and ("$($c.Lines[0])").Trim()) {
                            return ("$($c.Lines[0])").Trim()
                        }
                        $bs = [string][char]92
                        $rel = $wslPath.Replace('/', $bs)
                        if (-not $rel.StartsWith($bs)) { $rel = $bs + $rel }
                        return ($bs + $bs + 'wsl.localhost' + $bs + $Config.Distro + $rel)
                    }
                } catch { }
            }
        }
    }
    return ''
}

function Show-Status {
    param($Config, $Status, [switch]$HideGame)
    if ([string]::IsNullOrWhiteSpace($Config.Distro)) {
        Write-Row 'Platform' 'Windows native build (no WSL required)' 'White'
    } else {
        Write-Row 'WSL distribution' ("{0} (user {1})" -f $Config.Distro, $Config.WslUser) 'White'
    }
    Write-Row 'Folder' $Config.Target 'White'

    $portableRoot = Get-RepoRoot
    $portablePath = $false
    try {
        $portablePath = (Resolve-Path -LiteralPath $Config.Target).ProviderPath -ieq (Resolve-Path -LiteralPath $portableRoot).ProviderPath
    } catch { }
    if ((Test-PortableBundle) -and [string]::IsNullOrWhiteSpace($Config.Distro) -and $portablePath) {
        Write-Row 'Co-op build' 'portable release (prebuilt exe + DLLs)' 'Green'
        $portableExe = Get-NativeExeStatus $Config
        if ($portableExe) {
            Write-Row 'Game exe' $portableExe 'Green'
        } else {
            Write-Row 'Game exe' 'missing from this release folder' 'Red'
        }
        if (-not $HideGame) {
            if (Test-GameFolder $Config.GameFolder) {
                Write-Row 'Game folder' $Config.GameFolder 'Green'
            } elseif ($Config.GameFolder) {
                Write-Row 'Game folder' ("INVALID: " + $Config.GameFolder) 'Red'
            } else {
                Write-Row 'Game folder' 'not chosen yet' 'Yellow'
            }
        }
        return
    }

    if ($Status.TARGET_OK -ne '1') {
        Write-Row 'Checkout state' 'not accessible' 'Red'
        if ($Status.ERROR) { Write-Warn $Status.ERROR }
        return
    }

    $head = $Status.HEAD
    if ($Status.BASE_OK -eq '1') {
        Write-Row 'Upstream commit' ("{0} (tested base)" -f $head) 'Green'
    } else {
        Write-Row 'Upstream commit' ("{0} (not the tested base)" -f $head) 'Yellow'
    }

    switch ($Status.PATCH) {
        'installed' {
            Write-Row 'Co-op mod patches' 'installed' 'Green'
        }
        'clean' {
            Write-Row 'Co-op mod patches' 'not installed (stock online menu)' 'Yellow'
        }
        'conflict' {
            Write-Row 'Co-op mod patches' 'do not apply to this checkout' 'Red'
        }
        default {
            Write-Row 'Co-op mod patches' 'unknown' 'Yellow'
        }
    }

    $native = Get-NativeExeStatus $Config
    if ($Status.BINARY -eq '1') {
        Write-Row 'Game binary' 'built (private/build/rayman)' 'Green'
    } elseif ($native) {
        Write-Row 'Game binary' 'WSL binary not built (Play uses the native Windows exe)' 'Gray'
    } else {
        Write-Row 'Game binary' 'not built yet' 'Red'
    }

    if ($Status.OBJ -eq '1') {
        Write-Row 'Lifted objects' 'present' 'Green'
    } else {
        Write-Row 'Lifted objects' 'missing (pipeline not run)' 'Yellow'
    }

    if ([string]::IsNullOrWhiteSpace($Config.Distro)) {
        Write-Row 'Launch method' 'native Windows exe (double-click friendly)' 'Gray'
    } elseif ($Status.PLAY_WSL -eq '1') {
        Write-Row 'Launch script' 'play-wsl.sh found (used by WSL Play)' 'Green'
    } else {
        Write-Row 'Launch script' 'standard launcher' 'Gray'
    }

    if (-not [string]::IsNullOrWhiteSpace($Config.Distro)) {
        $dxvkParts = @()
        if ($Status.DXVK_DEFAULT -eq '1') { $dxvkParts += 'checkout 3.1.1' }
        if ($Status.DXVK_OLD -eq '1') { $dxvkParts += 'old 1.9.2 fallback' }
        if ($dxvkParts.Count -gt 0) {
            Write-Row 'DXVK native' ($dxvkParts -join ' + ') 'Green'
        } elseif ($native) {
            Write-Row 'DXVK native' 'not found (WSL fallback only)' 'Gray'
        } else {
            Write-Row 'DXVK native' 'not found (game may not render)' 'Red'
        }

        if ($Status.DZN -eq '1') {
            Write-Row 'Mesa Dozen (WSL Vulkan)' 'found' 'Green'
        } elseif ($native) {
            Write-Row 'Mesa Dozen (WSL Vulkan)' 'not found at /opt/mesa-dzn (WSL fallback only)' 'Gray'
        } else {
            Write-Row 'Mesa Dozen (WSL Vulkan)' 'not found at /opt/mesa-dzn' 'Yellow'
        }
    }

    # Supported native Windows executable: Play prefers it when present.
    if ($native) {
        Write-Row 'Native Windows build' ('found: ' + $native) 'Green'
        Write-Info 'Play launches this native Windows exe directly; the WSL build stays as the fallback.'
    } else {
        Write-Row 'Native Windows build' 'not found (Play uses the WSL build)' 'Gray'
    }

    if (-not $HideGame) {
        if (Test-GameFolder $Config.GameFolder) {
            Write-Row 'Game folder' $Config.GameFolder 'Green'
        } elseif ($Config.GameFolder) {
            Write-Row 'Game folder' ("INVALID: " + $Config.GameFolder) 'Red'
        } else {
            Write-Row 'Game folder' 'not chosen yet' 'Yellow'
        }
    }
}
