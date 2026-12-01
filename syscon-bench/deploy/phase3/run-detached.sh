#!/usr/bin/env bash
# Run the Phase 3 matrix on VM01 in the background and persist state + report.
# Invoked by benchctl.sh from the Mac. Do not use this as a replacement for
# the Mac-side ./run-matrix.sh when you are on the LAN with the laptop.
#
#   PHASE3_ORCHESTRATOR=vm01 ./run-detached.sh --engine clickhouse --scenario spikes
#   ./run-detached.sh --status
#   ./run-detached.sh --stop
#
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
RUNS_DIR="${PHASE3_RUNS_DIR:-$ROOT/runs}"
CURRENT_LINK="$RUNS_DIR/current"
MATRIX="$ROOT/deploy/phase3/run-matrix.sh"

usage() {
  cat <<'EOF'
Run Phase 3 detached on VM01 (state + report under runs/).

  ./run-detached.sh [run-matrix args...]
  ./run-detached.sh --status
  ./run-detached.sh --stop
  ./run-detached.sh --follow

Environment: same as run-matrix.sh (PRELOAD_ROWS, BENCH_SECONDS, REPORT_OUT,
COMPOSE_PROJECT, …). Forces PHASE3_ORCHESTRATOR=vm01.
EOF
}

write_state() {
  local status="$1"
  local run_dir="$2"
  local pid="${3:-}"
  local err="${4:-}"
  local now
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  mkdir -p "$run_dir"
  python3 - "$status" "$run_dir" "$pid" "$err" "$now" <<'PY'
import json, sys
status, run_dir, pid, err, now = sys.argv[1:6]
payload = {
    "status": status,
    "run_id": run_dir.rstrip("/").split("/")[-1],
    "pid": int(pid) if pid.isdigit() else None,
    "updated_at": now,
    "report": f"{run_dir}/report.md",
    "log": f"{run_dir}/run.log",
    "error": err,
}
open(f"{run_dir}/state.json", "w", encoding="utf-8").write(json.dumps(payload, indent=2) + "\n")
PY
}

current_run_dir() {
  if [[ -L "$CURRENT_LINK" || -d "$CURRENT_LINK" ]]; then
    readlink -f "$CURRENT_LINK" 2>/dev/null || readlink "$CURRENT_LINK"
  fi
}

cmd_status() {
  local run_dir
  run_dir="$(current_run_dir || true)"
  if [[ -z "${run_dir:-}" || ! -f "$run_dir/state.json" ]]; then
    echo '{"status":"idle","run_id":null}'
    return 0
  fi
  python3 - <<PY
import json, os, pathlib
p = pathlib.Path("$run_dir") / "state.json"
st = json.loads(p.read_text())
pid = st.get("pid")
if st.get("status") == "running" and pid:
    try:
        os.kill(int(pid), 0)
    except ProcessLookupError:
        st["status"] = "failed"
        st["error"] = st.get("error") or "process exited without final state"
        p.write_text(json.dumps(st, indent=2) + "\n")
    except PermissionError:
        pass
print(json.dumps(st, indent=2))
PY
}

cmd_stop() {
  local run_dir pid
  run_dir="$(current_run_dir || true)"
  if [[ -z "${run_dir:-}" ]]; then
    echo "no current run"
    return 0
  fi
  pid="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("pid") or "")' "$run_dir/state.json" 2>/dev/null || true)"
  if [[ -n "$pid" ]]; then
    echo "stopping pid $pid (process group)"
    kill -TERM "-$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null || true
    sleep 2
    kill -KILL "-$pid" 2>/dev/null || kill -KILL "$pid" 2>/dev/null || true
  fi
  write_state "stopped" "$run_dir" "$pid" "stopped by operator"
  echo "stopped"
}

cmd_follow() {
  local run_dir
  run_dir="$(current_run_dir || true)"
  if [[ -z "${run_dir:-}" || ! -f "$run_dir/run.log" ]]; then
    echo "no current run log" >&2
    return 1
  fi
  exec tail -n 100 -f "$run_dir/run.log"
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi
if [[ "${1:-}" == "--status" ]]; then
  cmd_status
  exit 0
fi
if [[ "${1:-}" == "--stop" ]]; then
  cmd_stop
  exit 0
fi
if [[ "${1:-}" == "--follow" ]]; then
  cmd_follow
  exit 0
fi

if [[ -L "$CURRENT_LINK" || -d "$CURRENT_LINK" ]]; then
  existing="$(cmd_status)"
  if echo "$existing" | python3 -c 'import json,sys; st=json.load(sys.stdin); raise SystemExit(0 if st.get("status")=="running" else 1)'; then
    echo "a run is already active:" >&2
    echo "$existing" >&2
    exit 1
  fi
fi

RUN_ID="$(date -u +%Y%m%dT%H%M%SZ)"
RUN_DIR="$RUNS_DIR/$RUN_ID"
mkdir -p "$RUN_DIR"
ln -sfn "$RUN_DIR" "$CURRENT_LINK"

export REPORT_OUT="${REPORT_OUT:-$RUN_DIR/report.md}"
if [[ "$REPORT_OUT" != /* ]]; then
  REPORT_OUT="$ROOT/$REPORT_OUT"
  export REPORT_OUT
fi
export PHASE3_ORCHESTRATOR=vm01
export PHASE3_GEN_IP="${PHASE3_GEN_IP:-192.168.100.20}"

printf '# Phase 3 report\n\nDetached run %s on VM01.\n\n' "$RUN_ID" >"$REPORT_OUT"
if [[ $# -gt 0 ]]; then
  printf '%s\n' "$@" >"$RUN_DIR/argv.txt"
else
  : >"$RUN_DIR/argv.txt"
fi
{
  echo "RUN_ID=$RUN_ID"
  echo "REPORT_OUT=$REPORT_OUT"
  echo "PHASE3_ORCHESTRATOR=vm01"
  env | grep -E '^(PRELOAD_|BENCH_|COMPOSE_|DASHBOARD_|PROMETHEUS_|GRAFANA_|PROM_|SKIP_|VM[123]|REMOTE_DIR|PHASE3_|HOST_CLICKHOUSE|HOST_ELASTICSEARCH|HOST_LOKI|HOST_VICTORIALOGS)=' || true
} >"$RUN_DIR/env.txt"

cat >"$RUN_DIR/worker.sh" <<EOF
#!/usr/bin/env bash
set -euo pipefail
cd "$ROOT"
export REPORT_OUT=$(printf '%q' "$REPORT_OUT")
export PHASE3_ORCHESTRATOR=vm01
export PHASE3_GEN_IP=$(printf '%q' "$PHASE3_GEN_IP")
# shellcheck disable=SC1091
set -a
# Re-export common bench env captured at start time.
if [[ -f $(printf '%q' "$RUN_DIR/env.txt") ]]; then
  while IFS= read -r line; do
    case "\$line" in
      *=*) export "\$line" ;;
    esac
  done < $(printf '%q' "$RUN_DIR/env.txt")
fi
set +a
ARGS=()
if [[ -s $(printf '%q' "$RUN_DIR/argv.txt") ]]; then
  mapfile -t ARGS < $(printf '%q' "$RUN_DIR/argv.txt")
fi
set +e
if [[ \${#ARGS[@]} -eq 0 ]]; then
  $(printf '%q' "$MATRIX")
else
  $(printf '%q' "$MATRIX") "\${ARGS[@]}"
fi
rc=\$?
set -e
python3 - $(printf '%q' "$RUN_DIR") $(printf '%q' "$RUN_ID") $(printf '%q' "$REPORT_OUT") "\$rc" <<'PY'
import json, datetime, sys
run_dir, run_id, report, rc = sys.argv[1:5]
rc = int(rc)
payload = {
    "status": "done" if rc == 0 else "failed",
    "run_id": run_id,
    "pid": None,
    "updated_at": datetime.datetime.utcnow().strftime("%Y-%m-%dT%H:%M:%SZ"),
    "report": report,
    "log": f"{run_dir}/run.log",
    "error": "" if rc == 0 else f"run-matrix exit {rc}",
}
open(f"{run_dir}/state.json", "w", encoding="utf-8").write(json.dumps(payload, indent=2) + "\n")
PY
exit \$rc
EOF
chmod +x "$RUN_DIR/worker.sh"

set +e
setsid "$RUN_DIR/worker.sh" >>"$RUN_DIR/run.log" 2>&1 &
worker_pid=$!
set -e

write_state "running" "$RUN_DIR" "$worker_pid" ""
echo "started run_id=$RUN_ID pid=$worker_pid"
echo "log=$RUN_DIR/run.log"
echo "report=$REPORT_OUT"
echo "status: $ROOT/deploy/phase3/run-detached.sh --status"
