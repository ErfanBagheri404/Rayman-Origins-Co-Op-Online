##############################################################################
# wizard-banner.ps1 - welcome banner
# The banner shown at the top of every command-line and interactive action.
# Dot-sourced by windows-launcher.ps1; do not run this file directly.
##############################################################################

function Write-Banner {
    try { Clear-Host } catch { }
    Write-Host ""
    Write-Host "  ==============================================================" -ForegroundColor DarkYellow
    Write-Host "    RAYMAN ORIGINS  /  ONLINE CO-OP" -ForegroundColor Yellow
    Write-Host "    Windows setup and launch wizard" -ForegroundColor Gray
    Write-Host "  ==============================================================" -ForegroundColor DarkYellow
    Write-Host ""
}

function Write-Welcome {
    # First-run welcome text: shown once per run before the install flow starts.
    Write-Host "  Welcome! First run: I can install WSL/Ubuntu requirements, build upstream, and install the co-op mod." -ForegroundColor White
    Write-Info 'You need a Rayman Origins PC install. The first build downloads packages and takes ~10-20 minutes.'
    Write-Info 'Play launches a native Windows exe when one is present, otherwise it uses the WSL build through WSLg.'
    Write-Info 'Every step below is labeled and every prompt explains what your answer controls.'
}
