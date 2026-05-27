# wall-e-valuation installer — Windows (PowerShell)
# Usage: Right-click → Run with PowerShell
#        Or from a PowerShell prompt: .\install.ps1
#
# If you see an error about execution policy, run this first:
#   Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned

$ErrorActionPreference = "Stop"

$SkillSrc  = "skill.md"
$SkillName = "annotate.md"
$RepoUrl   = "https://github.com/yaphet17/wall-e-valuation"

# ── Colours ────────────────────────────────────────────────────────────────────
function Ok   { param($msg) Write-Host "✓ $msg" -ForegroundColor Green }
function Warn { param($msg) Write-Host "⚠ $msg" -ForegroundColor Yellow }
function Err  { param($msg) Write-Host "✗ $msg" -ForegroundColor Red }

Write-Host ""
Write-Host "  wall-e-valuation installer" -ForegroundColor Cyan
Write-Host "  ──────────────────────────"
Write-Host ""

# ── Locate skill.md ────────────────────────────────────────────────────────────
if (-not (Test-Path $SkillSrc)) {
    Err "skill.md not found in the current directory."
    Write-Host "   Make sure you are running this script from inside the"
    Write-Host "   wall-e-valuation folder you downloaded and unzipped."
    Read-Host "Press Enter to exit"
    exit 1
}

# ── Build list of candidate skill directories ──────────────────────────────────
$skillDirs = [System.Collections.Generic.List[string]]::new()

# Claude Code — global skills
$claudeCodeDir = Join-Path $env:USERPROFILE ".claude\skills"
$skillDirs.Add($claudeCodeDir)

# Claude Desktop — Windows
$claudeDesktopDir = Join-Path $env:APPDATA "Claude\skills"
if (Test-Path (Join-Path $env:APPDATA "Claude")) {
    $skillDirs.Add($claudeDesktopDir)
}

# ── Install to every detected location ────────────────────────────────────────
$installed = 0
foreach ($dir in $skillDirs) {
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Copy-Item -Path $SkillSrc -Destination (Join-Path $dir $SkillName) -Force
    Ok "Skill installed → $dir\$SkillName"
    $installed++
}

# ── Python dependencies ────────────────────────────────────────────────────────
Write-Host ""
Write-Host "  Checking Python dependencies…"

$pythonCmd = $null
foreach ($cmd in @("python", "python3", "py")) {
    if (Get-Command $cmd -ErrorAction SilentlyContinue) {
        $pythonCmd = $cmd
        break
    }
}

if (-not $pythonCmd) {
    Warn "Python not found."
    Write-Host "   Install Python 3.10+ from https://python.org (check 'Add to PATH')"
    Write-Host "   then run: pip install -r requirements.txt"
} else {
    $pyVer = & $pythonCmd -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')" 2>$null
    $parts = $pyVer -split "\."
    $major = [int]$parts[0]; $minor = [int]$parts[1]

    if ($major -lt 3 -or ($major -eq 3 -and $minor -lt 10)) {
        Warn "Python $pyVer found, but 3.10+ is required."
        Write-Host "   Upgrade at https://python.org, then run: pip install -r requirements.txt"
    } else {
        $check = & $pythonCmd -c "import anthropic, openai, pandas, openpyxl, dotenv" 2>&1
        if ($LASTEXITCODE -eq 0) {
            Ok "Python dependencies already installed (Python $pyVer)"
        } else {
            Write-Host "   Installing with pip…"
            & $pythonCmd -m pip install -r requirements.txt --quiet
            if ($LASTEXITCODE -eq 0) {
                Ok "Python dependencies installed (Python $pyVer)"
            } else {
                Warn "pip install had issues. Run manually: pip install -r requirements.txt"
            }
        }
    }
}

# ── Done ───────────────────────────────────────────────────────────────────────
Write-Host ""
Write-Host "  +---------------------------------------------------------+" -ForegroundColor Cyan
Write-Host "  |  wall-e-valuation is installed!                        |" -ForegroundColor Cyan
Write-Host "  |                                                         |" -ForegroundColor Cyan
Write-Host "  |  Next steps:                                            |" -ForegroundColor Cyan
Write-Host "  |    1. Restart Claude Code or Claude Desktop             |" -ForegroundColor Cyan
Write-Host "  |    2. Open any conversation and type: /annotate         |" -ForegroundColor Cyan
Write-Host "  |                                                         |" -ForegroundColor Cyan
Write-Host "  |  Docs: $RepoUrl" -ForegroundColor Cyan
Write-Host "  +---------------------------------------------------------+" -ForegroundColor Cyan
Write-Host ""

Read-Host "Press Enter to close"
