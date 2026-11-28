# setup.ps1 - Windows PowerShell environment setup
# Usage: powershell -ExecutionPolicy Bypass -File setup.ps1
#
#   1. Finds Python 3.12+ (offers to install it via winget if missing)
#   2. Creates .\venv (reuses it if it already uses Python 3.12+)
#   3. Installs requirements.txt
#   4. Registers the "Rebind Rise (venv)" Jupyter kernel
#   5. Installs the VS Code extensions (if `code` is on PATH)
#   6. Runs notebook\test_setup.ipynb to verify everything

Set-Location -Path $PSScriptRoot

$KernelName    = "rebind-rise"
$KernelDisplay = "Rebind Rise (venv)"

function ok($m)   { Write-Host "  [OK]   $m" -ForegroundColor Green }
function err($m)  { Write-Host "  [FAIL] $m" -ForegroundColor Red }
function info($m) { Write-Host "  -->    $m" -ForegroundColor Cyan }
function warn($m) { Write-Host "  [WARN] $m" -ForegroundColor Yellow }
function step($m) { Write-Host ""; Write-Host "  $m" -ForegroundColor White }

Write-Host "====================================================="
Write-Host "  Rebind Rise - Environment Setup"
Write-Host "====================================================="

if (-not (Test-Path "requirements.txt")) {
    err "requirements.txt not found next to setup.ps1. Is this the full repo?"
    exit 1
}

# ── 1. Python ────────────────────────────────────────────────────────────────
step "[1/6] Checking Python"

$script:PyExe  = $null   # executable to run
$script:PyArgs = @()     # extra leading args (for the `py -3.x` launcher)
$script:PyVer  = $null

$versionCheck = "import sys; sys.exit(0 if sys.version_info >= (3, 12) else 1)"

function Test-Python([string]$exe, [string[]]$pre) {
    try {
        & $exe @pre -c $versionCheck 2>$null | Out-Null
        if ($LASTEXITCODE -ne 0) { return $false }
        $script:PyExe  = $exe
        $script:PyArgs = $pre
        $script:PyVer  = ((& $exe @pre --version 2>&1) | Out-String).Trim()
        return $true
    } catch { return $false }
}

function Find-Python {
    # 1. py launcher (the most reliable on Windows)
    if (Get-Command py -ErrorAction SilentlyContinue) {
        foreach ($v in @("-3.15", "-3.14", "-3.13", "-3.12")) {
            if (Test-Python "py" @($v)) { return $true }
        }
    }
    # 2. Names on PATH. python.exe in WindowsApps may be a Store stub; the version check rejects it.
    foreach ($n in @("python3.15", "python3.14", "python3.13", "python3.12", "python3", "python")) {
        if (Get-Command $n -ErrorAction SilentlyContinue) {
            if (Test-Python $n @()) { return $true }
        }
    }
    # 3. Typical install folders that may not be on PATH
    $roots = @("$env:LOCALAPPDATA\Programs\Python", "$env:ProgramFiles", "C:\")
    foreach ($r in $roots) {
        if (-not (Test-Path $r)) { continue }
        $dirs = Get-ChildItem -Path $r -Directory -Filter "Python3*" -ErrorAction SilentlyContinue | Sort-Object Name -Descending
        foreach ($d in $dirs) {
            $exe = Join-Path $d.FullName "python.exe"
            if ((Test-Path $exe) -and (Test-Python $exe @())) { return $true }
        }
    }
    return $false
}

if (Find-Python) {
    ok "Found $script:PyVer"
} else {
    warn "Python 3.12+ not found - trying to install it with winget"
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        winget install --id Python.Python.3.12 --silent --accept-source-agreements --accept-package-agreements
        $env:PATH = [Environment]::GetEnvironmentVariable("PATH", "Machine") + ";" + [Environment]::GetEnvironmentVariable("PATH", "User")
    } else {
        err "winget is not available."
        Write-Host "  Install Python 3.12+ from https://www.python.org/downloads/"
        Write-Host "  (tick 'Add python.exe to PATH'), then open a NEW PowerShell and re-run this script."
        exit 1
    }
    if (Find-Python) {
        ok "Using $script:PyVer"
    } else {
        err "Python 3.12+ still not found."
        Write-Host "  Close this window, open a NEW PowerShell, and re-run this script."
        exit 1
    }
}

# ── 2. Virtual environment ───────────────────────────────────────────────────
step "[2/6] Virtual environment (.\venv)"

$venvPy = Join-Path $PSScriptRoot "venv\Scripts\python.exe"

function Test-Venv {
    if (-not (Test-Path $venvPy)) { return $false }
    & $venvPy -c $versionCheck 2>$null | Out-Null
    return ($LASTEXITCODE -eq 0)
}

if (Test-Venv) {
    ok "venv\ already exists ($(((& $venvPy --version 2>&1) | Out-String).Trim())) - reusing it"
} else {
    if (Test-Path "venv") {
        warn "venv\ is broken or uses an older Python - recreating it"
        Remove-Item -Recurse -Force "venv"
    }
    info "Creating venv\ with $script:PyVer"
    $pe = $script:PyExe
    $pa = $script:PyArgs
    & $pe @pa -m venv venv
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $venvPy)) {
        err "Could not create the virtual environment."
        exit 1
    }
    ok "venv\ created"
}

# We call the venv's python.exe directly, so no activation (and no execution-policy issue) is needed here.

# ── 3. Dependencies ──────────────────────────────────────────────────────────
step "[3/6] Installing dependencies (1-3 minutes on first run)"

& $venvPy -m pip install --upgrade pip --quiet 2>$null
if ($LASTEXITCODE -ne 0) { warn "pip upgrade failed - continuing" }

& $venvPy -m pip install -r requirements.txt --quiet
if ($LASTEXITCODE -ne 0) {
    err "Package installation failed."
    Write-Host "  Run it by hand to see the full error:"
    Write-Host "    venv\Scripts\Activate.ps1"
    Write-Host "    pip install -r requirements.txt"
    Write-Host "  Behind a corporate proxy / SSL interception, add:"
    Write-Host "    --trusted-host pypi.org --trusted-host files.pythonhosted.org"
    exit 1
}
ok "All packages installed"

# ── 4. Jupyter kernel ────────────────────────────────────────────────────────
step "[4/6] Registering Jupyter kernel"

& $venvPy -m ipykernel install --user --name=$KernelName --display-name=$KernelDisplay 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    err "Kernel registration failed"
    exit 1
}
ok "Kernel '$KernelDisplay' registered"

# ── 5. VS Code ───────────────────────────────────────────────────────────────
step "[5/6] VS Code extensions"

if (Get-Command code -ErrorAction SilentlyContinue) {
    foreach ($ext in @("ms-toolsai.jupyter", "ms-python.python")) {
        & code --install-extension $ext --force 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) { ok "VS Code extension: $ext" }
        else { warn "Could not install $ext - install it from the VS Code Extensions panel" }
    }
} else {
    warn "'code' command not found - skipping (optional)"
    Write-Host "  Install the 'Jupyter' and 'Python' extensions (Microsoft) from the VS Code Extensions panel (Ctrl+Shift+X)."
}

# ── 6. Verify ────────────────────────────────────────────────────────────────
step "[6/6] Verifying: running notebook\test_setup.ipynb"

$tmpDir = Join-Path ([IO.Path]::GetTempPath()) ("rebind_rise_" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tmpDir | Out-Null
$logFile = Join-Path $tmpDir "log.txt"

& $venvPy -m jupyter nbconvert --to notebook --execute `
    --ExecutePreprocessor.timeout=120 `
    --ExecutePreprocessor.kernel_name=$KernelName `
    --output-dir $tmpDir --output out.ipynb `
    notebook\test_setup.ipynb *> $logFile
$nbExit = $LASTEXITCODE

if ($nbExit -eq 0) {
    ok "Verification notebook ran without errors"
    Remove-Item -Recurse -Force $tmpDir -ErrorAction SilentlyContinue
} else {
    err "Verification notebook failed:"
    Get-Content $logFile -Tail 30 | ForEach-Object { Write-Host "    $_" }
    Remove-Item -Recurse -Force $tmpDir -ErrorAction SilentlyContinue
    exit 1
}

Write-Host ""
Write-Host "=====================================================" -ForegroundColor Green
Write-Host "  Setup complete." -ForegroundColor Green
Write-Host "=====================================================" -ForegroundColor Green
Write-Host @"

  Next steps
    1. Add your API key:     Copy-Item .env.example .env     (then edit .env)
    2. Activate the venv:    venv\Scripts\Activate.ps1
    3. Open notebooks:       code .     (kernel: "Rebind Rise (venv)")
                         or  jupyter notebook

  See README.md for details.
"@
