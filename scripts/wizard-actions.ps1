##############################################################################
# wizard-actions.ps1 - menu and command actions: play, check, restore, guide, help
# The user-facing actions dispatched by the entry point.
# Dot-sourced by windows-launcher.ps1; do not run this file directly.
##############################################################################

function Do-Play {
    $cfg = Load-Config
    if (-not $cfg -or -not $cfg.Target) {
        throw 'No setup is saved yet. Choose [1] Install / update the co-op mod (or run Rayman-Co-Op.bat install) first.'
    }

    $st = Get-Status $cfg
    if ($st.TARGET_OK -ne '1') {
        throw ("The saved build folder is not accessible: " + $cfg.Target)
    }
    $native = Get-NativeExeStatus $cfg
    if (-not $native) {
        if ($st.PATCH -eq 'conflict') {
            throw 'The co-op patches do not apply to the saved checkout. Run [1] Install / update or [4] Restore first.'
        }
        if ($st.PATCH -ne 'installed') {
            throw 'The co-op mod is not installed in this checkout. Choose [1] Install / update first.'
        }
    }
    if ($st.BINARY -ne '1' -and -not $native) {
        throw 'No game build was found: neither the native Windows exe (Rayman Origins Co-op.exe) nor the WSL runtime (private/build/rayman). Build one in WSL, or download the portable Windows release; see docs/INSTALL.md.'
    }

    $game = Select-GameFolder $cfg
    if (-not $game) {
        Write-Warn 'Play cancelled (no game folder).'
        return $false
    }
    if ($game -ne $cfg.GameFolder) {
        $cfg.GameFolder = $game
        Save-Config $cfg
    }

    Write-Host ""
    Write-Host "  ==============================================================" -ForegroundColor DarkYellow
    Write-Host "    LAUNCHING RAYMAN ORIGINS" -ForegroundColor Yellow
    Write-Host "  ==============================================================" -ForegroundColor DarkYellow
    Write-Row 'Checkout' $cfg.Target 'White'
    Write-Row 'Game folder' $game 'White'
    if ($native) {
        Write-Row 'Windows exe' $native 'White'
        if ($cfg.Distro) {
            Write-Row 'WSL fallback' ("{0} / {1}" -f $cfg.Distro, $cfg.WslUser) 'Gray'
        }
    } else {
        Write-Row 'Native Windows exe' 'not found (using WSL build)' 'Gray'
        Write-Row 'WSL' ("{0} / {1}" -f $cfg.Distro, $cfg.WslUser) 'White'
    }
    Write-Row 'Tested game version' 'Rayman.Origins.v1.0.32504-GOG (all players must match)' 'Gray'
    Write-Host ""
    Write-Host "  IN-GAME ONLINE MENU (press F2):" -ForegroundColor Cyan
    Write-Host "    HOST   : F2 > CREATE ROOM"
    Write-Host "    FRIEND : F2 > ENTER ADDRESS > host IP > CONNECT"
    Write-Host "    HOST   : START GAME once the roster is full"
    Write-Host "    LAN    : JOIN A ROOM finds rooms on the same network automatically."
    Write-Host "    ONLINE : TCP 7777 AND UDP 7777 must reach the host, or use a virtual LAN IP."
    Write-Host ""
    Write-Info 'Keep this window open while playing. Closing it can close the game.'
    Write-Host ""

    if ($native) {
        Write-Info 'Starting native Windows game...'
        Write-Host ""
        $proc = $null
        try {
            $proc = Start-Process -FilePath $native -ArgumentList ('"' + $game + '"') -WorkingDirectory (Split-Path -Parent $native) -PassThru -ErrorAction Stop
        } catch {
            Write-Host ""
            Write-Err ("Could not start the native Windows game: " + $_.Exception.Message)
            Write-Info 'Check that Rayman Origins Co-op.exe and its DLLs are in the release/checkout folder; rebuild source builds in WSL with sh runtime/build-win.sh. See docs/WINDOWS_WIZARD.md.'
            return $false
        }
        if (-not $proc) {
            Write-Host ""
            Write-Err 'Could not start the native Windows game (no process was created).'
            Write-Info 'Check that Rayman Origins Co-op.exe and its DLLs are beside Rayman-Co-Op.bat (or in private/build-win for source builds); see docs/WINDOWS_WIZARD.md.'
            return $false
        }
        try {
            $proc.WaitForExit()
        } catch {
            Write-Host ""
            Write-Err ("Could not wait for the native Windows game to exit: " + $_.Exception.Message)
            return $false
        }
        $rc = $proc.ExitCode
    } else {
        Write-Info 'Starting WSL game... (the game window opens through WSLg)'
        Write-Host ""
        $rc = Invoke-HelperStream $cfg.Distro $cfg.WslUser @('launch', (Convert-ToWslArg $cfg.Target), (Convert-ToWslArg $game))
    }

    if ($rc -ne 0) {
        Write-Host ""
        if ($native) {
            Write-Err ("The native game exited with code {0}." -f $rc)
            Write-Info 'If it failed before opening a window, confirm Rayman Origins Co-op.exe and its DLLs are together in the release folder (source builds: rebuild in WSL with sh runtime/build-win.sh). See docs/WINDOWS_WIZARD.md.'
            Write-Info 'If it opened the stock menu, run option [1] Install / update and try again.'
        } else {
            Write-Err ("The game exited with code {0}." -f $rc)
            Write-Info 'If it failed before opening a window, run docs/INSTALL.md checks for WSLg, Vulkan (Mesa Dozen) and DXVK.'
            Write-Info 'If it opened the stock menu, run option [1] Install / update and try again.'
        }
        return $false
    }

    Write-Host ""
    Write-Ok 'Game closed.'
    return $true
}

function Do-Check {
    Write-Host "  Setup check" -ForegroundColor White
    Write-Host ""
    $cfg = Load-Config
    if (-not $cfg) {
        Write-Warn 'No setup is saved yet.'
        Write-Info 'Run [1] Install / update the co-op mod first.'
        return $false
    }

    $st = Get-Status $cfg
    Show-Status $cfg $st
    Write-Host ""

    $ready = $true
    $native = ''
    if ($st.TARGET_OK -ne '1') {
        Write-Err 'The build folder cannot be read. Run [1] Install / update to choose it again.'
        $ready = $false
    } else {
        $native = Get-NativeExeStatus $cfg
        if ($st.PATCH -ne 'installed' -and -not $native) {
            Write-Warn 'The co-op mod is not installed. Run [1] Install / update.'
            $ready = $false
        }
        if ($st.BINARY -ne '1' -and -not $native) {
            Write-Err 'No game build found: re-download the portable Windows release or build Rayman Origins Co-op.exe (runtime/build-win.sh) / the WSL runtime (private/build/rayman). See docs/INSTALL.md.'
            $ready = $false
        }
    }
    if (-not (Test-GameFolder $cfg.GameFolder)) {
        Write-Warn 'No valid game folder saved. Choose [2] Play to pick it.'
        $ready = $false
    }

    if ($ready) {
        if ($native) {
            Write-Ok 'This setup is ready to play. Choose [2] Play online co-op (native Windows build).'
        } else {
            Write-Ok 'This setup is ready to play. Choose [2] Play online co-op (WSL build).'
        }
    } else {
        Write-Info 'Fix the items marked above, then run Check again.'
    }
    Write-Host ""
    Write-Info 'Online guides: README.md, docs/PLAYING.md, docs/PORT_FORWARDING.md, docs/WINDOWS_WIZARD.md'
    return $ready
}

function Do-Restore {
    if (Test-PortableBundle) {
        Write-Host "  Restore the original online mode" -ForegroundColor White
        Write-Info 'This portable folder contains the prebuilt co-op exe; there are no source files to restore.'
        Write-Info 'To play the unmodified game, use your normal Rayman Origins launcher instead.'
        return $true
    }
    Write-Host "  Restore the original online mode" -ForegroundColor White
    Write-Info 'This copies the backed-up upstream netplay files back and rebuilds the runtime.'
    Write-Host ""
    $cfg = Load-Config
    if (-not $cfg) { throw 'No setup is saved yet. Run [1] Install / update first.' }

    $st = Get-Status $cfg
    if ($st.TARGET_OK -ne '1') { throw ("The saved checkout is not accessible: " + $cfg.Target) }
    if ($st.PATCH -eq 'clean') {
        Write-Info 'The co-op mod is not installed in this checkout; nothing to restore.'
        return $true
    }
    if ($st.PATCH -eq 'conflict' -and -not $st.ERROR) {
        Write-Info 'The tree looks partly patched; restore will use the saved originals in private/coop-install-backup if present.'
    }

    if (-not $script:AutoYes) {
        if (-not (Confirm-Question 'Restore the original upstream files and rebuild the runtime?' $false)) {
            Write-Warn 'Restore cancelled.'
            return $false
        }
    }

    $rc = Invoke-HelperStream $cfg.Distro $cfg.WslUser @('restore', (Convert-ToWslArg $cfg.Target))
    if ($rc -ne 0) {
        throw ("Restore failed with exit code {0}. It needs private/coop-install-backup with both .orig files. See docs/INSTALL.md." -f $rc)
    }

    $st2 = Get-Status $cfg
    Write-Host ""
    if ($st2.TARGET_OK -eq '1' -and $st2.PATCH -eq 'clean') {
        if ($st2.BINARY -eq '1') {
            Write-Ok 'Original upstream online files are restored and the runtime is rebuilt.'
        } else {
            Write-Ok 'Original upstream online files are restored. This checkout has no WSL runtime, so there was no WSL build to rebuild.'
            Write-Info 'A native Windows exe in private/build-win is not changed by Restore.'
        }
        return $true
    }
    Write-Warn 'Restore finished, but the files are not back to clean upstream. Check the output above.'
    return $false
}

function Do-Guide {
    Write-Host "  ONLINE PLAY GUIDE" -ForegroundColor Yellow
    Write-Host ""

    Write-Host "  SAME WI-FI / LAN" -ForegroundColor Cyan
    Write-Host @'
    Host  : F2 > CREATE ROOM
    Friend: F2 > JOIN A ROOM (automatic discovery), or ENTER ADDRESS > host LAN IP > CONNECT
    Host  : START GAME once everyone is listed
    If rooms do not appear, allow UDP 7778 in the host firewall or use ENTER ADDRESS with its LAN IP.
'@ -ForegroundColor Gray

    Write-Host ""
    Write-Host "  DIFFERENT CITIES - DIRECT IP (router port forwarding)" -ForegroundColor Cyan
    Write-Host @'
    1. Host router: forward BOTH TCP 7777 and UDP 7777 to the host PC's LAN IP.
       (TCP fills the room; UDP carries inputs. TCP alone stalls after START GAME.)
    2. Host shares the PUBLIC IP (for example https://api.ipify.org), not the room panel's private IP.
    3. Friend: F2 > ENTER ADDRESS > public IP > CONNECT. Host: START GAME.
    4. WSL2 must use mirrored networking (or forward inside WSL); CGNAT cannot be port-forwarded.
    Full walkthrough: docs\PORT_FORWARDING.md
'@ -ForegroundColor Gray

    Write-Host ""
    Write-Host "  VIRTUAL LAN / MESH VPN (no router settings, no public IP)" -ForegroundColor Cyan
    Write-Host @'
    Use a private virtual LAN so every player gets a virtual IP on the same network:
      - Tailscale (same tailnet), ZeroTier (same network ID), Radmin VPN or Hamachi.
    Host  : F2 > CREATE ROOM. Note this machine's virtual IP, for example:
              Tailscale: tailscale ip -4   |   ZeroTier: Managed IP   |   Radmin/Hamachi: VPN IPv4
    Friend: F2 > ENTER ADDRESS > host's VIRTUAL IP > CONNECT. Host: START GAME.
    - On WSL, install/run the VPN inside WSL (or check the virtual adapter is visible in WSL). The
      game runs inside WSL; ip addr inside WSL should show the virtual IP.
    - Use ENTER ADDRESS: LAN discovery broadcast usually does not cross a VPN. UDP 7778 and router
      port-forward rules are not needed for this path.
    - The service must pass BOTH TCP and UDP 7777 between all players. If the room fills but the
      game stalls after START GAME, UDP is blocked; enable its relay/direct-UDP option or switch.
    - PacketRaft and game accelerator VPNs are not virtual LANs: they route traffic to a server for
      ping/restrictions but do not put players on one LAN or accept inbound connections for you.
'@ -ForegroundColor Gray

    Write-Host ""
    Write-Host "  GAME VERSION" -ForegroundColor Cyan
    Write-Host @'
    All players must use the same Rayman Origins PC version and the same mod build.
    Tested configuration: Rayman.Origins.v1.0.32504-GOG. Do not mix game versions or editions
    in one room (desyncs or failed starts can result).
'@ -ForegroundColor Gray

    Write-Host ""
    Write-Info 'More reading: README.md (Play across the internet / Virtual LAN), docs/PLAYING.md, docs/PORT_FORWARDING.md'
    return $true
}

function Do-SetupHelp {
    Write-Host "  FIRST-TIME REQUIREMENTS / TROUBLESHOOTING" -ForegroundColor Yellow
    Write-Host ""
    Write-Host @'
    WHAT THIS WIZARD DOES
      Portable release: remembers your Rayman Origins game folder and Play launches the included
      Rayman Origins Co-op.exe directly; no WSL, patch step or compile is needed.
      Source build: finds or prepares your WSL distro and RaymanOriginsPCRecomp checkout, applies the
      English co-op patches, rebuilds the runtime and remembers your game folder. Play launches a
      native Windows exe directly when present; otherwise it runs the WSL build through WSLg.

    WHAT FIRST-TIME SETUP CAN DO AUTOMATICALLY
      1. Install WSL2 + Ubuntu (approve the Windows Administrator prompt; restart if asked).
      2. Install Ubuntu build packages and the Python packages (capstone, pefile, pillow).
      3. Clone the upstream netplay branch at the tested commit and prepare DXVK native.
      4. Run tools/full_pipeline.sh to build the game, then apply and verify the co-op patches.
      This downloads several hundred MB and takes about 10-20 minutes on the first build.

    WHAT YOU STILL NEED
      - A legal PC copy of Rayman Origins for PC, installed on Windows.
        Tested by us: Rayman.Origins.v1.0.32504-GOG (DRM-free GOG install).
        All players must use the same game version, data and mod build; do not mix GOG/Steam/other builds.
      - The portable Windows x64 release ZIP already contains Rayman Origins Co-op.exe and its DLLs, or
        a source checkout with a native Windows exe at <checkout>/private/build-win/Rayman Origins Co-op.exe
        (or %RAYMAN_NATIVE_EXE%) / a WSL build. Rebuild the native exe in WSL with:
        cd <checkout> && sh runtime/build-win.sh
        If no native exe exists, Play falls back to WSL, which needs internet for the first build and
        WSLg Vulkan graphics. If WSLg fails, Mesa Dozen and/or DXVK native may need docs/INSTALL.md.

    COMMON PROBLEMS
      - "No checkout found": accept the automatic first-time setup, or type an existing checkout path.
      - "No game build was found": build the native exe with sh runtime/build-win.sh in WSL, or run
        RAYMAN_GAME="<game folder>" SKIP_A64=1 sh tools/full_pipeline.sh for the WSL build.
      - "Native game exits before a window": rebuild private/build-win in WSL and confirm its DLLs
        are beside Rayman Origins Co-op.exe; see docs/WINDOWS_WIZARD.md.
      - Setup stopped after WSL install: restart Windows and run Rayman-Co-Op.bat again.
      - "WSL game exits before a window": check WSLg, Vulkan (Mesa Dozen) and DXVK in docs/INSTALL.md.
      - Room connects, then stalls after START GAME: UDP 7777 is not reaching the host.
      - Nothing connects across cities: forward TCP 7777 + UDP 7777, or use a private virtual LAN / mesh VPN.

    FILES
      README.md                  overview, install steps, internet and virtual LAN tutorials
      docs/INSTALL.md            upstream build and manual mod installation
      docs/PORT_FORWARDING.md    router, firewall, CGNAT and WSL2 port forwarding
      docs/PLAYING.md            controls, ports, saves and versions
      docs/WINDOWS_WIZARD.md     this wizard's options and command line
'@ -ForegroundColor Gray
    return $true
}

function Show-Menu {
    while ($true) {
        Write-Banner
        $cfg = Load-Config
        if ($cfg) {
            Write-Host ("  Setup: {0} | {1}" -f $cfg.Distro, $cfg.Target) -ForegroundColor DarkGray
            if ($cfg.GameFolder) { Write-Host ("  Game : {0}" -f $cfg.GameFolder) -ForegroundColor DarkGray }
        } else {
            Write-Host '  No setup saved yet. Start with [1].' -ForegroundColor DarkGray
        }
        Write-Host ""
        Write-Host '  [1]  Install / update the co-op mod' -ForegroundColor White
        Write-Host '  [2]  Play online co-op' -ForegroundColor White
        Write-Host '  [3]  Check my setup' -ForegroundColor White
        Write-Host '  [4]  Restore the original online mode' -ForegroundColor White
        Write-Host '  [5]  Online play guide (LAN / internet / virtual LAN)' -ForegroundColor White
        Write-Host '  [6]  First-time requirements / troubleshooting' -ForegroundColor White
        Write-Host '  [0]  Exit' -ForegroundColor DarkGray
        Write-Host ""
        $choice = Read-Input 'Choose an option:'

        switch ($choice) {
            '1' {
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
            '2' {
                try { [void](Do-Play) } catch { Write-Host ""; Write-Err $_.Exception.Message }
                Pause-ForUser
            }
            '3' {
                try { [void](Do-Check) } catch { Write-Host ""; Write-Err $_.Exception.Message }
                Pause-ForUser
            }
            '4' {
                try { [void](Do-Restore) } catch { Write-Host ""; Write-Err $_.Exception.Message }
                Pause-ForUser
            }
            '5' {
                try { [void](Do-Guide) } catch { Write-Host ""; Write-Err $_.Exception.Message }
                Pause-ForUser
            }
            '6' {
                try { [void](Do-SetupHelp) } catch { Write-Host ""; Write-Err $_.Exception.Message }
                Pause-ForUser
            }
            '0' { return }
            'q' { return }
            'exit' { return }
            default {
                Write-Warn 'Enter a number from the menu.'
                Start-Sleep -Milliseconds 500
            }
        }
    }
}

function Show-Usage {
    Write-Host ""
    Write-Host '  Rayman Origins Online Co-Op - Windows wizard' -ForegroundColor Yellow
    Write-Host ''
    Write-Host '  Usage:'
    Write-Host '    Rayman-Co-Op.bat                Open the interactive menu (first run starts setup)'
    Write-Host '    Rayman-Co-Op.bat install        Set up the portable release, or find/build a WSL checkout'
    Write-Host '    Rayman-Co-Op.bat play           Launch the portable/native Windows exe, else the WSL build'
    Write-Host '    Rayman-Co-Op.bat check          Print setup status'
    Write-Host '    Rayman-Co-Op.bat restore        Restore the original upstream online files (source build)'
    Write-Host '    Rayman-Co-Op.bat guide          Print the LAN / internet / virtual LAN guide'
    Write-Host '    Rayman-Co-Op.bat help           Show this help'
    Write-Host ''
    Write-Host '  Options:'
    Write-Host '    -Yes             Accept detected/default answers'
    Write-Host '    -NoPause         Do not wait for Enter at the end (for scripts)'
    Write-Host '    -Target <folder> Configure a native Windows source checkout directly'
    Write-Host ''
}
