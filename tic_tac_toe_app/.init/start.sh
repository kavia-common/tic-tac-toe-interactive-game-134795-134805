#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/kavia/workspace/code-generation/tic-tac-toe-interactive-game-134795-134805/tic_tac_toe_app"
cd "$WORKSPACE"
export PATH="${HOME:-/root}/.local/bin:$PATH"
LOG=/tmp/streamlit.log
PIDFILE=/tmp/streamlit_app.pid
# Idempotent start: if PID file exists and process running, skip; else start with setsid so PID is streamlit process
if [ -f "$PIDFILE" ]; then
  PID=$(cat "$PIDFILE" 2>/dev/null || true)
  if [ -n "$PID" ] && kill -0 "$PID" 2>/dev/null; then
    echo "streamlit already running pid=$PID"
    exit 0
  else
    rm -f "$PIDFILE" || true
  fi
fi
# Launch streamlit in background, record PID of the streamlit process (use python -m streamlit)
setsid bash -c "exec python3 -m streamlit run app.py --server.headless true --server.port 8501 --server.address 0.0.0.0 >>\"$LOG\" 2>&1" &
# give the process a moment to spawn and write its PID
sleep 0.5
# find the streamlit main process (python3 -m streamlit)
STREAMLIT_PID=$(pgrep -f "python3 -m streamlit" | head -n1 || true)
if [ -n "$STREAMLIT_PID" ]; then
  echo "$STREAMLIT_PID" > "$PIDFILE"
  echo "started streamlit pid=$STREAMLIT_PID"
  exit 0
else
  echo "failed to start streamlit; check $LOG" >&2
  exit 2
fi
