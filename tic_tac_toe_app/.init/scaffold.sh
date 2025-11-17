#!/usr/bin/env bash
set -euo pipefail
# Create minimal Streamlit app, requirements, tests, start/stop helpers in workspace
WORKSPACE="/home/kavia/workspace/code-generation/tic-tac-toe-interactive-game-134795-134805/tic_tac_toe_app"
mkdir -p "$WORKSPACE/tests"
# Minimal app.py using in-memory session state
cat > "$WORKSPACE/app.py" <<'PY'
import streamlit as st
st.set_page_config(page_title='Tic Tac Toe')
if 'board' not in st.session_state:
    st.session_state.board = [['' for _ in range(3)] for _ in range(3)]
if 'turn' not in st.session_state:
    st.session_state.turn = 'X'
st.title('Tic Tac Toe (Minimal)')
for r in range(3):
    cols = st.columns(3)
    for c in range(3):
        label = st.session_state.board[r][c] or ' '
        if cols[c].button(label, key=f'{r}-{c}'):
            if not st.session_state.board[r][c]:
                st.session_state.board[r][c] = st.session_state.turn
                st.session_state.turn = 'O' if st.session_state.turn == 'X' else 'X'
st.write('Board state:')
st.write(st.session_state.board)
PY
# requirements placeholder
cat > "$WORKSPACE/requirements.txt" <<'TXT'
streamlit>=1.30,<2.0
pytest
TXT
# basic pytest
cat > "$WORKSPACE/tests/test_app.py" <<'PYT'
def test_placeholder():
    assert 1 + 1 == 2
PYT
# start helper: use setsid on python3 -m streamlit to get real PID
cat > "$WORKSPACE/start_streamlit.sh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/kavia/workspace/code-generation/tic-tac-toe-interactive-game-134795-134805/tic_tac_toe_app"
export PATH="${HOME:-/root}/.local/bin:$PATH"
export STREAMLIT_SERVER_HEADLESS=true
cd "$WORKSPACE"
PIDFILE=/tmp/streamlit_app.pid
LOG=/tmp/streamlit.log
# idempotent guard: if recorded PID is live and matches command, exit
if [ -f "$PIDFILE" ]; then
  SAV=$(cat "$PIDFILE" 2>/dev/null || true)
  SPID=${SAV%%:*}
  PGID=${SAV##*:}
  if [ -n "$SPID" ] && kill -0 "$SPID" >/dev/null 2>&1; then
    CMD=$(ps -p "$SPID" -o args= 2>/dev/null || true)
    case "$CMD" in
      *"streamlit run"*|*"python3 -m streamlit"*) exit 0 ;;
    esac
    rm -f "$PIDFILE"
  else
    rm -f "$PIDFILE" || true
  fi
fi
# Start streamlit deterministically via python module in its own session
setsid python3 -m streamlit run "$WORKSPACE/app.py" --server.headless true --server.port 8501 --server.address 0.0.0.0 >"$LOG" 2>&1 &
SPID=$!
# wait a moment for process to settle and capture PGID
sleep 1
PGID=$(ps -o pgid= "$SPID" | tr -d ' ' || true)
echo "$SPID:$PGID" > "$PIDFILE"
SH
chmod +x "$WORKSPACE/start_streamlit.sh"
# stop helper: validate recorded PID/PGID and kill process group only if it matches streamlit
cat > "$WORKSPACE/stop_streamlit.sh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/kavia/workspace/code-generation/tic-tac-toe-interactive-game-134795-134805/tic_tac_toe_app"
export PATH="${HOME:-/root}/.local/bin:$PATH"
PIDFILE=/tmp/streamlit_app.pid
LOG=/tmp/streamlit.log
if [ -f "$PIDFILE" ]; then
  DATA=$(cat "$PIDFILE" 2>/dev/null || true)
  SPID=${DATA%%:*}
  PGID=${DATA##*:}
  if [ -n "$SPID" ] && kill -0 "$SPID" >/dev/null 2>&1; then
    CMD=$(ps -p "$SPID" -o args= 2>/dev/null || true)
    case "$CMD" in
      *"streamlit run"*|*"python3 -m streamlit"*)
        if [ -n "$PGID" ]; then
          kill -TERM -"$PGID" >/dev/null 2>&1 || true
        else
          kill -TERM "$SPID" >/dev/null 2>&1 || true
        fi
        sleep 1
        ;;
      *)
        echo "recorded PID does not match streamlit invocation; refusing to kill" >&2
        ;;
    esac
  fi
  rm -f "$PIDFILE" || true
fi
# best-effort cleanup of stray matches
pgrep -f "streamlit run .*app.py" | while read -r P; do
  kill -TERM "$P" >/dev/null 2>&1 || true
done
SH
chmod +x "$WORKSPACE/stop_streamlit.sh"

# Also write concise .init scripts per policy: scaffold done
INIT_DIR=".init"
mkdir -p "$INIT_DIR"
cp "$WORKSPACE/start_streamlit.sh" "$INIT_DIR/start.sh" || true
cp "$WORKSPACE/stop_streamlit.sh" "$INIT_DIR/stop.sh" || true
cp "$WORKSPACE/app.py" "$INIT_DIR/app.py" || true
cp "$WORKSPACE/requirements.txt" "$INIT_DIR/requirements.txt" || true
cp -r "$WORKSPACE/tests" "$INIT_DIR/tests" || true
chmod +x "$INIT_DIR/start.sh" "$INIT_DIR/stop.sh" || true

# Done
