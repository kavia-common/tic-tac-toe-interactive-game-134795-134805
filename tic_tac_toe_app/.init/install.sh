#!/usr/bin/env bash
set -euo pipefail
# Minimal install helper: prefer existing streamlit >=1.30,<2.0; otherwise install to --user
TMP_LOG=/tmp/pip_install.log
# check python3 and pip
command -v python3 >/dev/null 2>&1 || { echo "python3 not found" >&2; exit 2; }
python3 -m pip --version >/dev/null 2>&1 || { echo "pip not available" >&2; exit 3; }
# check existing streamlit via python module
HAS_STREAMLIT=1
if python3 -c "import streamlit, pkgutil, pkg_resources, sys; v=streamlit.__version__ if hasattr(streamlit,'__version__') else '0'; print(v)" >/dev/null 2>&1; then
  V=$(python3 -c "import streamlit; print(getattr(streamlit,'__version__','0'))") || V=0
  # simple semantic check: major.minor
  case "$V" in
    1.[3-9]*|1.[0-2]*|1.30*|1.3[0-9]*) SKIP=1 ;;
    *) SKIP=0 ;;
  esac
else
  SKIP=0
fi
if [ "${SKIP:-0}" -eq 1 ]; then
  exit 0
fi
# install into user site if not present
REQUIREMENTS="/home/kavia/workspace/code-generation/tic-tac-toe-interactive-game-134795-134805/tic_tac_toe_app/requirements.txt"
if [ -f "$REQUIREMENTS" ]; then
  python3 -m pip install --user -r "$REQUIREMENTS" >"$TMP_LOG" 2>&1 || (tail -n 200 "$TMP_LOG" && exit 4)
else
  python3 -m pip install --user "streamlit>=1.30,<2.0" pytest >"$TMP_LOG" 2>&1 || (tail -n 200 "$TMP_LOG" && exit 4)
fi
# verify
python3 -m streamlit --version >/dev/null 2>&1 || { tail -n 200 "$TMP_LOG"; exit 5; }
