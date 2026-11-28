# Rebind Rise - Environment Setup

Get a working Python environment for the Rebind Rise cohort: a virtual environment, all dependencies, a Jupyter kernel, and a check that proves it works.

You need **Python 3.12 or newer** and **git**. Everything else is installed for you.

## 1. Quick start (recommended)

### Mac / Linux

```bash
git clone https://github.com/mahadevTW/rebind_rise_setup.git rebind_rise_setup
cd rebind_rise_setup
bash setup.sh
```

### Windows

Open **PowerShell** (not Command Prompt):

```powershell
git clone https://github.com/mahadevTW/rebind_rise_setup.git rebind_rise_setup
cd rebind_rise_setup
powershell -ExecutionPolicy Bypass -File setup.ps1
```

The script will:

1. Find Python 3.12+ (if it is missing, it installs it: Homebrew or the official python.org installer on Mac, apt/dnf on Linux, winget on Windows)
2. Create a virtual environment in `venv/`
3. Install everything in `requirements.txt`
4. Register a Jupyter kernel called **Rebind Rise (venv)**
5. Install the VS Code Jupyter and Python extensions (only if the `code` command exists)
6. Run `notebook/test_setup.ipynb` to verify the whole setup

If every step prints `[OK]` and you see **Setup complete**, you are done. The script is safe to re-run.

## 2. Manual setup (your own virtual environment)

Use this if you prefer to control the environment yourself, or the script does not work for you.

**First check your Python version. You need 3.12 or newer.** The default `python3` on a fresh Mac is often 3.9, which is too old: `pip install` will fail with a confusing "No matching distribution found for fastmcp" error. If your version is older, install a newer one from [python.org](https://www.python.org/downloads/) or with `brew install python@3.12`.

### Mac / Linux

```bash
python3 --version               # must say 3.12 or higher; if not, use python3.12 / python3.13 / python3.14 below
python3.12 -m venv venv         # use whichever 3.12+ command you have, e.g. python3.13
source venv/bin/activate
python --version                # confirm: 3.12+ inside the venv
pip install --upgrade pip
pip install -r requirements.txt
python -m ipykernel install --user --name=rebind-rise --display-name="Rebind Rise (venv)"
python tools/check_env.py
```

### Windows (PowerShell)

```powershell
py -3 --version                 # must say 3.12 or higher
py -3 -m venv venv
venv\Scripts\Activate.ps1
python --version                # confirm: 3.12+ inside the venv
python -m pip install --upgrade pip
pip install -r requirements.txt
python -m ipykernel install --user --name=rebind-rise --display-name="Rebind Rise (venv)"
python tools\check_env.py
```

`check_env.py` should end with `All checks passed.` The venv can have any name or location; `venv/` is just the convention (it is git-ignored). If you use a different one, select its interpreter in your editor and register the kernel from it with the `ipykernel install` line above.

To leave the environment, run `deactivate`.

## 3. Add your OpenAI API key

```bash
cp .env.example .env            # Windows: Copy-Item .env.example .env
```

Open `.env` and replace the placeholder with your real key: `OPENAI_API_KEY=sk-...`. Never commit `.env` (it is git-ignored).

## 4. Open notebooks

### VS Code (recommended)

```bash
source venv/bin/activate        # Windows: venv\Scripts\Activate.ps1
code .
```

Open a notebook, click the kernel picker (top right), and choose **Rebind Rise (venv)**. Run cells with `Shift+Enter`. Start with `notebook/test_setup.ipynb`.

### Browser

```bash
source venv/bin/activate        # Windows: venv\Scripts\Activate.ps1
jupyter notebook
```

Pick the **Rebind Rise (venv)** kernel when prompted.

## Troubleshooting

| Problem | Fix |
|---|---|
| PowerShell: "running scripts is disabled" | Run once: `Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser`, then re-run. Or keep using the `-ExecutionPolicy Bypass` command above. |
| `Activate.ps1` is blocked | Same fix as above. |
| Mac: script asks for your password during Python install | Expected. The official python.org installer needs admin rights; type your Mac login password (nothing shows while typing). |
| "Python 3.12+ not found" right after the script installed it | Close the terminal, open a new one, and re-run the script. |
| Windows: `python` opens the Microsoft Store | Install Python from python.org (tick **Add python.exe to PATH**) or use `py -3`. |
| Linux: `venv` creation fails | `sudo apt install python3-venv` (or `python3.12-venv`). |
| `pip install` fails with "No matching distribution found for fastmcp" | Your Python is older than 3.12. Check `python --version` inside the venv, delete the `venv` folder, and recreate it with a newer Python. |
| `pip install` fails with SSL errors (corporate network) | Add `--trusted-host pypi.org --trusted-host files.pythonhosted.org` to the pip command. |
| Notebook cannot find the kernel | Re-run the `ipykernel install` line from section 2, then restart VS Code / Jupyter. |
| Notebook uses the wrong Python | Pick **Rebind Rise (venv)** in the kernel picker. In the first verification cell, `Kernel` must point inside this repo's `venv`. |
| Windows VS Code: "Error loading webview ... service worker" | Close VS Code and start it with `code . --disable-gpu`. |
| Start over | Delete the `venv` folder and run the setup script again. |

## What is in this repo

| Path | Purpose |
|---|---|
| `setup.sh` | Mac / Linux setup script |
| `setup.ps1` | Windows setup script |
| `requirements.txt` | Python dependencies |
| `.env.example` | Template for your API key |
| `notebook/test_setup.ipynb` | Verification notebook |
| `tools/check_env.py` | Checks Python, packages, and API key (used by the notebook; also runnable on its own) |
| `.vscode/extensions.json` | VS Code recommends the Jupyter and Python extensions |
