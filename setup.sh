#!/usr/bin/env bash
# setup.sh - Mac / Linux environment setup
# Usage: bash setup.sh
#
#   1. Finds Python 3.12+ (offers to install it via brew/apt/dnf if missing)
#   2. Creates ./venv (reuses it if it already uses Python 3.12+)
#   3. Installs requirements.txt
#   4. Registers the "Rebind Rise (venv)" Jupyter kernel
#   5. Installs the VS Code extensions (if `code` is on PATH)
#   6. Runs notebook/test_setup.ipynb to verify everything

set -u
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1

GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'
ok()   { echo -e "${GREEN}  [OK]   $1${NC}"; }
fail() { echo -e "${RED}  [FAIL] $1${NC}"; }
info() { echo -e "${CYAN}  -->    $1${NC}"; }
warn() { echo -e "${YELLOW}  [WARN] $1${NC}"; }
step() { echo ""; echo -e "${BOLD}  $1${NC}"; }

KERNEL_NAME="rebind-rise"
KERNEL_DISPLAY="Rebind Rise (venv)"

echo -e "${BOLD}=====================================================${NC}"
echo -e "${BOLD}  Rebind Rise - Environment Setup${NC}"
echo -e "${BOLD}=====================================================${NC}"

if [[ ! -f requirements.txt ]]; then
    fail "requirements.txt not found next to setup.sh. Is this the full repo?"
    exit 1
fi

# -- 1. Python --
step "[1/6] Checking Python"

PYTHON=""
PYTHON_VERSION=""

find_python() {
    local names=(python3.15 python3.14 python3.13 python3.12 python3 python)
    local dirs=(
        /opt/homebrew/bin /usr/local/bin /usr/bin
        "$HOME/.pyenv/shims"
        /Library/Frameworks/Python.framework/Versions/3.*/bin
        "$HOME/miniconda3/bin" "$HOME/anaconda3/bin" "$HOME/miniforge3/bin" "$HOME/mambaforge/bin"
    )
    local candidates=() name dir exe
    for name in "${names[@]}"; do
        exe=$(command -v "$name" 2>/dev/null) && candidates+=("$exe")
    done
    for dir in "${dirs[@]}"; do
        [[ -d "$dir" ]] || continue
        for name in "${names[@]}"; do
            [[ -x "$dir/$name" ]] && candidates+=("$dir/$name")
        done
    done
    for exe in ${candidates[@]+"${candidates[@]}"}; do
        if "$exe" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 12) else 1)' 2>/dev/null; then
            PYTHON="$exe"
            PYTHON_VERSION="$("$exe" --version 2>&1 | awk '{print $2}')"
            return 0
        fi
    done
    return 1
}

if find_python; then
    ok "Found $PYTHON ($PYTHON_VERSION)"
else
    warn "Python 3.12+ not found - trying to install it"
    OS="$(uname -s)"
    if [[ "$OS" == "Darwin" ]] && command -v brew >/dev/null 2>&1; then
        info "brew install python@3.12"
        brew install python@3.12 || { fail "brew install failed"; exit 1; }
        export PATH="$(brew --prefix python@3.12)/bin:$PATH"
    elif [[ "$OS" == "Darwin" ]]; then
        # No Homebrew (typical on a new Mac): use the official python.org installer.
        PKG_URL="https://www.python.org/ftp/python/3.12.10/python-3.12.10-macos11.pkg"
        PKG_FILE="$(mktemp -d)/python-3.12.10-macos11.pkg"
        info "Homebrew not found - downloading the official Python 3.12 installer from python.org"
        if ! curl -fL --progress-bar -o "$PKG_FILE" "$PKG_URL"; then
            fail "Download failed. Check your internet connection or install Python manually:"
            echo "  https://www.python.org/downloads/   then re-run: bash setup.sh"
            exit 1
        fi
        info "Installing Python 3.12 (macOS will ask for your Mac password)"
        if ! sudo installer -pkg "$PKG_FILE" -target /; then
            fail "Python installer failed. Install it manually from https://www.python.org/downloads/ and re-run: bash setup.sh"
            exit 1
        fi
        rm -f "$PKG_FILE"
    elif [[ "$OS" == "Linux" ]] && command -v apt-get >/dev/null 2>&1; then
        info "sudo apt-get install python3.12 python3.12-venv"
        sudo apt-get update -q
        sudo apt-get install -y python3.12 python3.12-venv || {
            info "Trying the deadsnakes PPA"
            sudo apt-get install -y software-properties-common
            sudo add-apt-repository -y ppa:deadsnakes/ppa
            sudo apt-get update -q
            sudo apt-get install -y python3.12 python3.12-venv || { fail "apt install failed"; exit 1; }
        }
    elif [[ "$OS" == "Linux" ]] && command -v dnf >/dev/null 2>&1; then
        info "sudo dnf install python3.12"
        sudo dnf install -y python3.12 || { fail "dnf install failed"; exit 1; }
    else
        fail "Cannot auto-install Python on this system."
        echo "  Install Python 3.12+ from https://www.python.org/downloads/ (Mac: or install Homebrew from https://brew.sh)"
        echo "  then re-run: bash setup.sh"
        exit 1
    fi
    if find_python; then
        ok "Using $PYTHON ($PYTHON_VERSION)"
    else
        fail "Python 3.12+ still not found. Open a new terminal and re-run: bash setup.sh"
        exit 1
    fi
fi

# -- 2. Virtual environment --
step "[2/6] Virtual environment (./venv)"

create_venv() {
    if ! "$PYTHON" -m venv venv; then
        fail "Could not create the virtual environment."
        echo "  On Ubuntu/Debian try: sudo apt install python3-venv  (or python3.12-venv)"
        exit 1
    fi
}

if [[ -x venv/bin/python ]] && venv/bin/python -c 'import sys; sys.exit(0 if sys.version_info >= (3, 12) else 1)' 2>/dev/null; then
    ok "venv/ already exists ($(venv/bin/python --version 2>&1)) - reusing it"
else
    if [[ -e venv ]]; then
        warn "venv/ is broken or uses an older Python - recreating it"
        rm -rf venv
    fi
    info "Creating venv/ with $PYTHON"
    create_venv
    ok "venv/ created"
fi

# Use the venv's interpreter explicitly; no activation needed inside this script.
VPY="$PWD/venv/bin/python"

# -- 3. Dependencies --
step "[3/6] Installing dependencies (1-3 minutes on first run)"

"$VPY" -m pip install --upgrade pip --quiet 2>/dev/null || warn "pip upgrade failed - continuing"
if ! "$VPY" -m pip install -r requirements.txt --quiet; then
    fail "Package installation failed."
    echo "  Run it by hand to see the full error:"
    echo "    source venv/bin/activate && pip install -r requirements.txt"
    echo "  Behind a corporate proxy / SSL interception, add:"
    echo "    --trusted-host pypi.org --trusted-host files.pythonhosted.org"
    exit 1
fi
ok "All packages installed"

# -- 4. Jupyter kernel --
step "[4/6] Registering Jupyter kernel"

if "$VPY" -m ipykernel install --user --name="$KERNEL_NAME" --display-name="$KERNEL_DISPLAY" >/dev/null 2>&1; then
    ok "Kernel '$KERNEL_DISPLAY' registered"
else
    fail "Kernel registration failed"
    exit 1
fi

# -- 5. VS Code --
step "[5/6] VS Code extensions"

if command -v code >/dev/null 2>&1; then
    for ext in ms-toolsai.jupyter ms-python.python; do
        if code --install-extension "$ext" --force >/dev/null 2>&1; then
            ok "VS Code extension: $ext"
        else
            warn "Could not install $ext - install it from the VS Code Extensions panel"
        fi
    done
else
    warn "'code' command not found - skipping (optional)"
    echo "  To enable it: VS Code -> Command Palette -> 'Shell Command: Install code command in PATH'"
    echo "  Or install the 'Jupyter' and 'Python' extensions (Microsoft) from the Extensions panel."
fi

# -- 6. Verify --
step "[6/6] Verifying: running notebook/test_setup.ipynb"

TMPDIR_NB="$(mktemp -d)"
trap 'rm -rf "$TMPDIR_NB"' EXIT

if "$VPY" -m jupyter nbconvert --to notebook --execute \
        --ExecutePreprocessor.timeout=120 \
        --ExecutePreprocessor.kernel_name="$KERNEL_NAME" \
        --output-dir "$TMPDIR_NB" --output out.ipynb \
        notebook/test_setup.ipynb >"$TMPDIR_NB/log.txt" 2>&1; then
    ok "Verification notebook ran without errors"
else
    fail "Verification notebook failed:"
    tail -30 "$TMPDIR_NB/log.txt" | sed 's/^/    /'
    exit 1
fi

echo ""
echo -e "${GREEN}${BOLD}=====================================================${NC}"
echo -e "${GREEN}${BOLD}  Setup complete.${NC}"
echo -e "${GREEN}${BOLD}=====================================================${NC}"
cat <<'EOF'

  Next steps
    1. Add your API key:     cp .env.example .env     (then edit .env)
    2. Activate the venv:    source venv/bin/activate
    3. Open notebooks:       code .                   (kernel: "Rebind Rise (venv)")
                         or  jupyter notebook

  See README.md for details.
EOF
