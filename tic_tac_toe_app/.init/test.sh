#!/usr/bin/env bash
set -euo pipefail
# Run pytest from authoritative workspace and capture logs for diagnostics
WORKSPACE="/home/kavia/workspace/code-generation/tic-tac-toe-interactive-game-134795-134805/tic_tac_toe_app"
cd "$WORKSPACE"
# Ensure user-local bin is available for --user installs
export PATH="${HOME:-/root}/.local/bin:$PATH"
LOG=/tmp/pytest.log
# Run pytest via module to avoid PATH reliance; capture stdout/stderr to LOG
python3 -m pytest -q --disable-warnings >"$LOG" 2>&1 || { echo "pytest failed, showing last 200 lines of $LOG" >&2; tail -n 200 "$LOG" >&2; exit 5; }
# on success output short summary
echo "pytest_ok" > /tmp/pytest_summary.txt
