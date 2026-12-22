##############################################################################
# wizard-setup.ps1 - first-time / fresh-PC setup and install action
# Walks a new machine from no checkout to a patched, built checkout.
# Dot-sourced by windows-launcher.ps1; do not run this file directly.
##############################################################################

function Select-WslSetup {
    $distros = @()
    try {
        $distros = @(Get-DistroList)
    } catch {
        Write-Warn $_.Exception.Message
    }
    if ($distros.Count -eq 0) {
        # No distro at all: the installer explains what it will do and why.
        Install-WslUbuntu
        try {
            $distros = @(Get-DistroList)
        } catch {
            Write-Warn $_.Exception.Message
            $distros = @()
        }
        if ($distros.Count -eq 0) {
            throw 'WSL2 + Ubuntu installation was requested, but no distribution is visible yet. Restart Windows if the installer asked, finish the Ubuntu first-run username/password prompt if it opened, then double-click Rayman-Co-Op.bat again. First-time setup resumes at this step.'
        }
    }

    $distro = $null
    if ($distros.Count -eq 1) {
        $distro = $distros[0]
        Write-Info ("Only one WSL distribution is installed, so I will use it: " + $distro)
    } else {
        Write-Info 'Why this choice matters: the wizard installs, builds and launches everything inside ONE WSL distribution.'
        Write-Host "  Installed WSL distributions:" -ForegroundColor White
        for ($i = 0; $i -lt $distros.Count; $i++) {
            Write-Host (("    [{0}] {1}" -f ($i + 1), $distros[$i])) -ForegroundColor Gray
        }
        $defaultIndex = 1
        for ($i = 0; $i -lt $distros.Count; $i++) {
            if ($distros[$i] -notmatch '^docker-') { $defaultIndex = $i + 1; break }
        }
        Write-Info 'Docker-only distributions are skipped by default; pick the one you want the game to use.'
        if ($script:AutoYes) {
            $distro = $distros[$defaultIndex - 1]
            Write-Info ("Using distribution: " + $distro)
        } else {
            while (-not $distro) {
                $ans = Read-Input ("Distribution number to build and launch in [Enter = {0}]:" -f $defaultIndex)
                if ($ans -eq '') { $distro = $distros[$defaultIndex - 1]; break }
                $num = 0
                if ([int]::TryParse($ans, [ref]$num) -and $num -ge 1 -and $num -le $distros.Count) {
                    $distro = $distros[$num - 1]
                } else {
                    Write-Warn ("'" + $ans + "' is not a listed distribution. Enter a number from 1 to {0}, or press Enter for the default." -f $distros.Count)
                }
            }
        }
    }

    $defaultUser = $null
    try {
        $defaultUser = Get-DefaultWslUser $distro
    } catch {
        Write-Warn $_.Exception.Message
        Write-Info 'Trying the WSL root account while this distribution finishes its first-run setup...'
        $r = Invoke-WslCapture $distro 'root' @('id', '-un')
        $u = @($r.Lines | Where-Object { $_ -ne '' }) | Select-Object -First 1
        if ($r.ExitCode -ne 0 -or -not $u) {
            throw ("WSL distribution '" + $distro + "' is installed but not ready to run commands. Open Ubuntu once from the Start menu, finish its first-run username/password prompt, then run this wizard again. Details: " + $r.Text)
        }
        $defaultUser = ("$u").Trim()
    }

    $found = Find-CheckoutInDistro $distro $defaultUser
    if ($found) {
        Write-Host ""
        Write-Ok 'Found a RaymanOriginsPCRecomp checkout in WSL:'
        Write-Row 'Distribution' $found.Distro 'White'
        Write-Row 'WSL user' $found.WslUser 'White'
        Write-Row 'Checkout' $found.Target 'White'
        Write-Info 'Why this prompt: the mod patches this checkout, so using the right one avoids building a second copy.'
        if (-not (Confirm-Question 'Use this checkout for the co-op mod?' $true)) { $found = $null }
    }

    if (-not $found) {
        Write-Host ""
        Write-Warn ("No RaymanOriginsPCRecomp checkout was found in '" + $distro + "'.")
        Write-Info 'Fresh-PC setup can run completely inside WSL:'
        Write-Info '  Ubuntu build packages, the tested upstream netplay commit, Python packages,'
        Write-Info '  DXVK native (or the existing 1.9.2 fallback), and tools/full_pipeline.sh.'
        Write-Info 'Why the download: the co-op mod is a source patch, so upstream must be cloned and compiled once first.'
        Write-Info 'It downloads several hundred MB and takes about 10-20 minutes on the first run.'
        Write-Info 'WSL Vulkan graphics drivers are hardware-specific and still follow docs/INSTALL.md.'
        if (Confirm-Question ("Install the Ubuntu requirements and build upstream now in '" + $distro + "'? (recommended on a new PC)") $true) {
            $r = Invoke-WslCapture $distro 'root' @('id', '-u')
            $u = @($r.Lines | Where-Object { $_ -ne '' }) | Select-Object -First 1
            if ($r.ExitCode -ne 0 -or -not $u -or ("$u").Trim() -ne '0') {
                throw ("WSL root is not usable in '" + $distro + "', so the automatic build cannot start. Open Ubuntu once, finish its first-run setup, then run this wizard again. Details: " + $r.Text)
            }
            Write-Info 'The build will be prepared as root in /root/RaymanOriginsPCRecomp, the default location used by this wizard.'
            return [pscustomobject]@{ Distro = $distro; WslUser = 'root'; Target = '/root/RaymanOriginsPCRecomp'; NeedsBootstrap = $true }
        }
        Write-Info 'Skipping the automatic build. To reuse an existing checkout, enter its path below.'
        Write-Info 'Why: the wizard needs a folder that already contains the upstream netplay sources.'
        Write-Info 'Manual setup steps are in docs/INSTALL.md.'
        Write-Host ""
        while ($true) {
            $answer = Read-Input 'Checkout path (WSL or Windows path, leave blank to cancel):'
            if (-not $answer) { return $null }
            $resolved = Resolve-CheckoutForDistro $distro $defaultUser $answer
            if ($resolved) { return $resolved }
            Write-Warn "That path is not a RaymanOriginsPCRecomp checkout. It must contain runtime/src/netplay_session.c and runtime/src/netplay_menu.c."
            Write-Info 'Tip: you can drag the folder from Explorer into this window to paste its Windows path.'
        }
    }

    return $found
}

function Invoke-WslBootstrap {
    param([string]$Distro, [string]$Target, [string]$GameFolder)
    Write-Info 'Running the fresh-PC setup inside WSL as root. It installs Ubuntu packages, clones the tested upstream commit, prepares Python/DXVK, and runs tools/full_pipeline.sh.'
    Write-Info 'Why root: those packages and the /root checkout belong to the WSL system, not to your Windows account.'
    Write-Info 'This downloads several hundred MB and takes about 10-20 minutes; the WSL output is shown below.'
    $rc = Invoke-HelperStream $Distro 'root' @('setup', (Convert-ToWslArg $Target), (Convert-ToWslArg $GameFolder))
    if ($rc -ne 0) {
        throw ("First-time WSL setup failed with exit code {0}. The WSL output above names the step that failed; fix that step and run Install / update again. docs/INSTALL.md has manual recovery steps. Nothing outside WSL was changed." -f $rc)
    }
}

function Get-SetupGameFolder {
    param([string]$Existing = '')
    if (Test-GameFolder $Existing) { return $Existing }
    return (Select-GameFolder ([pscustomobject]@{ GameFolder = $Existing }))
}

function Install-WindowsNative {
    param([string]$Target, [string]$GameFolder = '')
    if ([string]::IsNullOrWhiteSpace($Target)) { throw 'No Windows build folder was given.' }
    if (-not (Test-Path -LiteralPath $Target -PathType Container)) {
        throw ("The Windows build folder does not exist: " + $Target)
    }
    $resolved = (Resolve-Path -LiteralPath $Target).ProviderPath
    $hasSource = Test-Path -LiteralPath (Join-Path $resolved 'runtime\src\netplay_menu.c') -PathType Leaf
    $native = Get-NativeExeInTarget $resolved
    if (-not $hasSource -and -not $native) {
        throw ("This folder is not a Rayman Origins PC recomp build: " + $resolved + ". Choose the folder that contains runtime\src\netplay_menu.c or Rayman Origins Co-op.exe.")
    }

    $cfg = [pscustomobject]@{
        Distro     = ''
        WslUser    = ''
        Target     = $resolved
        GameFolder = $GameFolder
    }
    if (-not (Test-GameFolder $GameFolder)) {
        $GameFolder = Get-SetupGameFolder $GameFolder
        if (-not $GameFolder) {
            Write-Warn 'Setup cancelled: no Rayman Origins game folder was chosen.'
            return $false
        }
        $cfg.GameFolder = $GameFolder
    }

    Save-Config $cfg
    $st = Get-Status $cfg
    Show-Status $cfg $st
    $native = Get-NativeExeStatus $cfg
    Write-Host ""
    if ($native) {
        Write-Ok 'Native Windows setup saved. Play launches the Windows exe directly; no WSL is needed.'
        Write-Info 'The source patches are optional for the prebuilt exe and remain available in patches\\.'
        return $true
    }
    Write-Warn 'The Windows source folder is saved, but no native game exe was found.'
    Write-Info 'Build it once in WSL with: sh runtime/build-win.sh (see docs/WINDOWS_WIZARD.md).'
    Write-Info 'Or download the portable Windows release, which already contains Rayman Origins Co-op.exe and its DLLs.'
    return $false
}

function Install-PortableBundle {
    $root = Get-RepoRoot
    $exe = Get-PortableExe
    if (-not $exe) {
        throw 'This portable folder is incomplete: Rayman Origins Co-op.exe is missing. Download the release ZIP again and keep all files together.'
    }
    $cfg = Load-Config
    $game = ''
    if ($cfg -and $cfg.GameFolder) { $game = $cfg.GameFolder }
    if (-not (Test-GameFolder $game)) {
        $game = Get-SetupGameFolder $game
        if (-not $game) {
            Write-Warn 'Setup cancelled: no Rayman Origins game folder was chosen.'
            return $false
        }
    }
    $newCfg = [pscustomobject]@{
        Distro     = ''
        WslUser    = ''
        Target     = $root
        GameFolder = $game
    }
    Save-Config $newCfg
    $st = Get-Status $newCfg
    Show-Status $newCfg $st
    Write-Host ""
    Write-Ok 'Portable Windows co-op build is ready. No WSL, patch step or compile is needed.'
    Write-Info 'The game files are read from your installed Rayman Origins folder; nothing is copied into it.'
    return $true
}

function Do-Install {
    Write-Host "  Install / update the English co-op mod" -ForegroundColor White

    if ($script:TargetOverride) {
        Write-Info 'Using the Windows build folder passed on the command line.'
        Write-Host ""
        $override = Clean-PathInput $script:TargetOverride
        $game = ''
        $saved = Load-Config
        if ($saved -and $saved.GameFolder) { $game = $saved.GameFolder }
        return (Install-WindowsNative $override $game)
    }

    if (Test-PortableBundle) {
        Write-Info 'This is the portable Windows release; no WSL or source build is required.'
        Write-Host ""
        return (Install-PortableBundle)
    }

    Write-Info 'Four labeled steps: choose WSL, prepare the checkout, apply the patches, verify and save.'
    Write-Info 'Every prompt says what your answer changes; every error says what failed and what to try next.'
    Write-Host ""

    $cfg = Load-Config
    $sel = $null

    # ---------------------------------------------------------------- Step 1/4
    Write-Step 1 4 'Choose the WSL distribution and checkout'
    Write-Info 'Why: the co-op mod patches RaymanOriginsPCRecomp sources, which are built and run inside WSL.'
    Write-Info 'If a setup is saved, I re-check that its checkout is still reachable before reusing it.'

    if ($cfg -and $cfg.Distro -and $cfg.Target) {
        Write-Host ""
        Write-Host "  Saved setup:" -ForegroundColor White
        Write-Row 'WSL distro' $cfg.Distro 'White'
        Write-Row 'WSL user' $cfg.WslUser 'White'
        Write-Row 'Checkout' $cfg.Target 'White'
        if (Confirm-Question 'Reuse this saved setup?' $true) {
            $probeCfg = [pscustomobject]@{ Distro = $cfg.Distro; WslUser = $cfg.WslUser; Target = $cfg.Target }
            $probe = Get-Status $probeCfg
            if ($probe.TARGET_OK -eq '1') {
                $sel = [pscustomobject]@{ Distro = $cfg.Distro; WslUser = $cfg.WslUser; Target = $cfg.Target; NeedsBootstrap = $false }
            } else {
                Write-Warn ("The saved checkout is not accessible: " + $cfg.Target)
                Write-Info 'Why: the folder may have been moved or deleted; searching WSL again instead of failing outright.'
            }
        }
        if (-not $sel) {
            Write-Host ""
            $sel = Select-WslSetup
        }
    } else {
        $sel = Select-WslSetup
    }

    if (-not $sel) {
        Write-Warn 'Setup cancelled at step 1 (no WSL checkout chosen). Nothing was changed.'
        return $false
    }

    $gameFolder = ''
    if ($cfg -and $cfg.GameFolder) { $gameFolder = $cfg.GameFolder }
    $newCfg = [pscustomobject]@{
        Distro     = $sel.Distro
        WslUser    = $sel.WslUser
        Target     = $sel.Target
        GameFolder = $gameFolder
    }

    # ---------------------------------------------------------------- Step 2/4
    Write-Step 2 4 'Prepare the checkout and build requirements'
    Write-Info 'Why: patches only apply cleanly to the tested upstream commit, and Play needs a compiled game binary.'
    $st = Get-Status $newCfg

    if ($sel.NeedsBootstrap) {
        if (-not (Test-GameFolder $gameFolder)) {
            $gameFolder = Get-SetupGameFolder $gameFolder
            if (-not $gameFolder) {
                Write-Warn 'Setup cancelled at step 2: no game folder was chosen. The build reads the game files, so it cannot run without one.'
                return $false
            }
            $newCfg.GameFolder = $gameFolder
        }
        Invoke-WslBootstrap $sel.Distro $sel.Target $gameFolder
        $st = Get-Status $newCfg
    }

    if ($st.TARGET_OK -ne '1') {
        throw ("Could not read the checkout as WSL user '" + $sel.WslUser + "': " + $sel.Target + ". Why: the folder must be readable from that WSL account. Check the path, or rerun Install and pick the checkout again.")
    }

    if ($st.PATCH -eq 'conflict') {
        Write-Warn 'The co-op patches do not apply to this checkout.'
        Write-Info 'Why: upstream changed the patched files, or the tree is only partly patched.'
        Write-Info 'Restore with option [4] if the mod was partly installed, or use a checkout at the tested commit:'
        Write-Info ('  ' + $script:BaseCommit)
        throw 'Patch conflict: cannot install the co-op mod into this checkout. Use a checkout at the tested commit (printed above), or restore first with option [4].'
    }

    if ($st.BINARY -ne '1') {
        Write-Host ""
        Write-Warn 'This checkout has not been built yet (private/build/rayman is missing).'
        Write-Info 'Why: the mod patches C sources; without a built binary there is nothing to launch.'
        Write-Info 'I can install the Ubuntu build requirements and run tools/full_pipeline.sh automatically.'
        Write-Info 'The first build takes about 10-20 minutes and downloads several hundred MB. It needs internet in WSL.'
        if (Confirm-Question 'Set up the requirements and build the game now? (recommended)' $true) {
            if (-not (Test-GameFolder $gameFolder)) {
                $gameFolder = Get-SetupGameFolder $gameFolder
                if (-not $gameFolder) {
                    Write-Warn 'Build setup cancelled at step 2: no game folder was chosen, and the pipeline reads the game files.'
                    return $false
                }
                $newCfg.GameFolder = $gameFolder
            }
            Invoke-WslBootstrap $sel.Distro $sel.Target $gameFolder
            $st = Get-Status $newCfg
            if ($st.TARGET_OK -ne '1') {
                throw ("The checkout is not readable after the first-time build: " + $sel.Target + ". Why: the build may have left the folder in a bad state. Rerun Install / update, or check docs/INSTALL.md.")
            }
            if ($st.BINARY -ne '1') {
                throw 'First-time setup finished, but private/build/rayman is still missing. Why: the pipeline did not finish successfully. Read the WSL output above, then rerun Install / update.'
            }
            if ($st.PATCH -eq 'conflict') {
                throw 'Patch conflict after first-time setup. Why: the built tree does not match the patched files. Restore with option [4] or use the tested upstream commit.'
            }
            Write-Ok 'Upstream requirements and game build are ready.'
        } else {
            Write-Warn 'Skipping the build. Patches will be applied without rebuilding the runtime.'
            Write-Info 'Why the warning: the game binary will still be missing, so Play cannot start until a build exists.'
            if (-not (Confirm-Question 'Apply the source patches and save this checkout anyway?' $true)) {
                return $false
            }
        }
    }

    Show-Status $newCfg $st

    # ---------------------------------------------------------------- Step 3/4
    if ($st.BINARY -eq '1') {
        Write-Step 3 4 'Apply the co-op patches and rebuild the runtime'
        if ($st.PATCH -eq 'installed') {
            Write-Info 'Why rebuild: the patches are already installed, so this refreshes the runtime after any source change.'
        } else {
            Write-Info 'Why: this writes the two co-op patches into the checkout and rebuilds the runtime so they take effect.'
        }
        Write-Info 'WSL output is shown below. A normal runtime rebuild takes under a minute.'
        Write-Host ""
        $rc = Invoke-HelperStream $sel.Distro $sel.WslUser @('install', (Convert-ToWslArg $sel.Target))
    } else {
        Write-Step 3 4 'Apply source patches (runtime rebuild skipped)'
        Write-Info 'Why: the checkout is not built, so only the source patches can be written now.'
        Write-Info 'WSL output is shown below.'
        Write-Host ""
        $rc = Invoke-HelperStream $sel.Distro $sel.WslUser @('patch', (Convert-ToWslArg $sel.Target))
    }
    if ($rc -ne 0) {
        Write-Host ""
        throw ("Installer failed with exit code {0}. Why: a patch or rebuild step failed; the WSL output above names it. docs/INSTALL.md has recovery steps, then rerun Install / update." -f $rc)
    }

    # ---------------------------------------------------------------- Step 4/4
    Write-Step 4 4 'Verify the result and save the setup'
    Write-Info 'Why: saving only after verification means Play always starts from a checkout that actually contains the mod.'
    $st2 = Get-Status $newCfg
    Show-Status $newCfg $st2

    if ($st2.TARGET_OK -ne '1' -or $st2.PATCH -ne 'installed') {
        throw 'The installer finished, but the patches are not visible in the checkout. Why: the patch step did not change the expected files. Read the output above, then rerun Install / update.'
    }

    Save-Config $newCfg

    if ($st2.BINARY -eq '1') {
        Write-Host ""
        Write-Ok 'The co-op mod is installed and the game binary is ready.'
        Write-Info 'Choose [2] Play online co-op to launch it.'
        Write-Info 'Game version: everyone must use the same version. Tested: Rayman.Origins.v1.0.32504-GOG.'
        return $true
    }

    Write-Host ""
    Write-Warn 'The source patches are installed, but the game is still not built.'
    Write-Info 'Run option [1] Install / update again and accept the automatic build, or inside WSL run:'
    Write-Info ('  cd ' + $sel.Target + ' && RAYMAN_GAME="<game folder>" SKIP_A64=1 sh tools/full_pipeline.sh')
    Write-Info 'See docs/INSTALL.md for WSL graphics details.'
    return $true
}
