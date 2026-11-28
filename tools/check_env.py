"""Environment check for Rebind Rise.

Run directly:   python tools/check_env.py
Or from a notebook (see notebook/test_setup.ipynb). Exit code is 0 only if everything required is present.
"""
import importlib
import os
import sys
from importlib.metadata import PackageNotFoundError, version
from pathlib import Path

MIN_PYTHON = (3, 12)

# (pip distribution name, import name)
REQUIRED = [
    ("openai", "openai"),
    ("tiktoken", "tiktoken"),
    ("httpx", "httpx"),
    ("python-dotenv", "dotenv"),
    ("tabulate", "tabulate"),
    ("fastapi", "fastapi"),
    ("uvicorn", "uvicorn"),
    ("jinja2", "jinja2"),
    ("sqlalchemy", "sqlalchemy"),
    ("fastmcp", "fastmcp"),
    ("jupyter", "jupyter_core"),
    ("notebook", "notebook"),
    ("ipykernel", "ipykernel"),
    ("nbconvert", "nbconvert"),
]


def repo_root():
    here = Path(__file__).resolve().parent
    for p in [here, *here.parents]:
        if (p / "requirements.txt").exists():
            return p
    return here.parent


def check_python():
    v = sys.version_info
    print(f"  Python   {sys.version.split()[0]}  ({sys.executable})")
    if (v.major, v.minor) < MIN_PYTHON:
        print(f"  [FAIL] Python {MIN_PYTHON[0]}.{MIN_PYTHON[1]}+ required, found {v.major}.{v.minor}")
        return 1
    print(f"  [OK]   Python {MIN_PYTHON[0]}.{MIN_PYTHON[1]}+")
    return 0


def check_packages():
    failures = 0
    for dist, module in REQUIRED:
        try:
            importlib.import_module(module)
            print(f"  [OK]   {dist:<15} {version(dist)}")
        except (ImportError, PackageNotFoundError) as e:
            print(f"  [FAIL] {dist:<15} {type(e).__name__}: {e}")
            failures += 1
    return failures


def check_openai_client():
    import openai

    openai.OpenAI(api_key="test-key-no-call-made")  # construction only, no network call
    print("  [OK]   openai client can be constructed (no API call made)")


def report_api_key():
    env_file = repo_root() / ".env"
    try:
        from dotenv import load_dotenv

        load_dotenv(env_file)
    except ImportError:
        pass
    key = os.environ.get("OPENAI_API_KEY", "")
    if key and not key.startswith("sk-your-key"):
        print("  [OK]   OPENAI_API_KEY is set")
    else:
        print("  [INFO] OPENAI_API_KEY not set yet - copy .env.example to .env and add your key before the AI labs")


def run():
    """Return the number of failed checks (0 = all good)."""
    failures = check_python()
    failures += check_packages()
    if failures == 0:
        check_openai_client()
    report_api_key()
    print()
    if failures:
        print(f"  {failures} check(s) failed. Activate your venv and run: pip install -r requirements.txt")
    else:
        print("  All checks passed.")
    return failures


if __name__ == "__main__":
    sys.exit(1 if run() else 0)
