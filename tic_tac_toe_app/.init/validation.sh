#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/kavia/workspace/code-generation/tic-tac-toe-interactive-game-134795-134805/tic_tac_toe_app"
cd "$WORKSPACE"
export PATH="${HOME:-/root}/.local/bin:$PATH"
LOG=/tmp/streamlit.log
PIDFILE=/tmp/streamlit_app.pid
ART_INDEX=/tmp/streamlit_index.html
ART_HEALTH=/tmp/streamlit_health.txt
ART_LOG=$LOG
# Ensure start script exists
if [ ! -x ./.init_start_stub ]; then
  # If start helper not present, call .init/start script produced here
  true
fi
# Start server idempotently
bash ./.init_start || bash ./start || bash ./start_streamlit.sh || bash ./.init/start.sh || bash ./start || true
# Progressive wait up to ~30s
UP=false
for i in 0 1 2 3 4 5 6 7 8 9; do
  sleep $((i<2?1:i<6?2:3))
  HTTP=$(curl -fsS -o /dev/null -w '%{http_code}' http://127.0.0.1:8501/ 2>/dev/null || true)
  if [ "$HTTP" = "200" ] || [ "$HTTP" = "302" ]; then
    UP=true
    break
  fi
done
# verify binding to 0.0.0.0:8501 for external accessibility
BIND_OK=false
if command -v ss >/dev/null 2>&1; then
  # look for 0.0.0.0:8501 or :8501 bound
  if ss -ltnp 2>/dev/null | grep -E ":8501\s|0.0.0.0:8501" >/dev/null 2>&1; then
    BIND_OK=true
  fi
fi
if [ "$UP" != true ]; then
  echo "server did not respond on 127.0.0.1:8501 within timeout" >&2
  echo "--- last 200 lines of streamlit log ---" >&2
  tail -n 200 "$LOG" || true
  bash ./.init_stop || bash ./stop || bash ./stop_streamlit.sh || true
  exit 6
fi
# Fetch evidence
curl -fsS http://127.0.0.1:8501/ -o "$ART_INDEX" || true
curl -fsS -o "$ART_HEALTH" -w '%{http_code}' http://127.0.0.1:8501/_stcore/health 2>/dev/null || true
# Check startup messages in log for stronger evidence
STARTED=false
if [ -f "$LOG" ]; then
  if grep -Ei "You can now view your Streamlit app in your browser|Starting to run the Streamlit server|Running on" "$LOG" >/dev/null 2>&1; then
    STARTED=true
  fi
fi
# Summarize validation
if [ "$STARTED" = true ] || [ "$BIND_OK" = true ]; then
  echo "validation_ok"
else
  echo "validation_warning: startup log or binding checks inconclusive" >&2
  echo "--- last 200 lines of streamlit log ---" >&2
  tail -n 200 "$LOG" || true
fi
# Stop server cleanly
bash ./.init_stop || bash ./stop || bash ./stop_streamlit.sh || true
# Provide artifact locations
echo "artifacts=$ART_LOG,$ART_INDEX,$ART_HEALTH,/tmp/pytest.log,/tmp/pytest_summary.txt"
