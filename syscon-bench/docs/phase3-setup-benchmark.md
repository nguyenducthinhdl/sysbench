# Phase 3 — setup, scripts, topology, reports

How to stand up the three VMs, run the matrix, and produce the markdown reports and slide figures. Workload contract, query mix, and scenario shapes stay in [phase3.md](phase3.md) and [contract.md](contract.md).

## Topology

Three Ubuntu VMs on `192.168.100.0/24`. SSH names are `VM01`, `VM02`, `VM03` in `~/.ssh/config` on the Mac. Port **2222**. User `thinhnd`.

```
Mac (optional orchestrator)
  SSH 2222
        │
        ▼
┌─────────────────────┐     ingest + queries      ┌──────────────────────────┐
│ VM01  192.168.100.20│ ────────────────────────► │ VM02  192.168.100.21     │
│ generator           │                           │ ClickHouse :8123         │
│ Prometheus          │  scrape engine + cAdvisor │ Loki        :3100        │
│ Grafana             │ ◄──────────────────────── │ cAdvisor    :8080        │
│ bench container     │                           │ CH metrics  :9363        │
└─────────────────────┘                           └──────────────────────────┘
        │
        │ ingest + queries / scrape
        ▼
┌──────────────────────────┐
│ VM03  192.168.100.22     │
│ Elasticsearch :9200      │
│ ES exporter   :9114      │
│ VictoriaLogs  :9428      │
│ cAdvisor      :8080      │
└──────────────────────────┘
```

One engine per case. Before each case the runner stops databases on **both** storage VMs and deletes their data volumes.

| Host | Role | Typical size (Nov 2026) |
| --- | --- | --- |
| VM01 | Generator, query client, Prometheus, Grafana, dashboard | 4 CPU, 16 GB, 56 G disk |
| VM02 | ClickHouse **or** Loki | 16 CPU, 31 GB, 56 G disk |
| VM03 | Elasticsearch **or** VictoriaLogs | 4 CPU, 16 GB, 56 G disk |

Free disk on the storage VM must be at least **8 GiB** or `run-matrix.sh` exits.

Engine HTTP endpoints the bench uses:

| Engine | Endpoint | Ready |
| --- | --- | --- |
| ClickHouse | `:8123` | `/ping` |
| Elasticsearch | `:9200` | `/` |
| Loki | `:3100` | `/ready` |
| VictoriaLogs | `:9428` | `/health` |

Prometheus on VM01 scrapes the storage address from [deploy/phase3/prometheus.yml.tmpl](../deploy/phase3/prometheus.yml.tmpl) (`__STORAGE_HOST__` replaced with the LAN IP). Storage IP is `tailscale ip -4` when that command exists, otherwise the IPv4 the storage VM uses toward VM01.

## SSH

### Mac → VMs

```
Host VM01
    HostName 192.168.100.20
    User thinhnd
    Port 2222
    IdentityFile ~/.ssh/id_ed25519

Host VM02
    HostName 192.168.100.21
    User thinhnd
    Port 2222
    IdentityFile ~/.ssh/id_ed25519

Host VM03
    HostName 192.168.100.22
    User thinhnd
    Port 2222
    IdentityFile ~/.ssh/id_ed25519
```

`ssh VM01`, `ssh VM02`, `ssh VM03` must work with BatchMode (no password prompt).

### VM01 → VM02 / VM03

Required when `PHASE3_ORCHESTRATOR=vm01`. Create a key on VM01, install the public key on the storage VMs, and put matching `Host VM02` / `Host VM03` stanzas in VM01 `~/.ssh/config` (port 2222).

```bash
# on VM01
ssh-keygen -t ed25519 -N "" -f ~/.ssh/syscon_bench_ed25519
cat ~/.ssh/syscon_bench_ed25519.pub
# append that line to ~/.ssh/authorized_keys on VM02 and VM03
ssh -o BatchMode=yes VM02 hostname
ssh -o BatchMode=yes VM03 hostname
```

## Host software

On every VM:

```bash
sudo apt-get update
sudo apt-get install -y docker.io docker-compose-v2 rsync python3
sudo usermod -aG docker "$USER"
# reconnect, then:
id   # must list docker
docker ps
```

Do not use the Docker snap. The Mac needs `go` (for `syscon-bench report` / `write`) and `rsync`. VM01 does not need Go if image `syscon-bench:local` already exists; the runner uses that image for `write` and `report`.

Checked-in ClickHouse auth is `admin` / `admin`.

## Copy the tree

From the laptop, repo module `syscon-bench/`:

```bash
rsync -a --exclude '.git' --exclude 'events.jsonl' --exclude 'runs' \
  syscon-bench/ VM01:syscon-bench/
rsync -a --exclude '.git' --exclude 'events.jsonl' --exclude 'runs' \
  syscon-bench/ VM02:syscon-bench/
rsync -a --exclude '.git' --exclude 'events.jsonl' --exclude 'runs' \
  syscon-bench/ VM03:syscon-bench/
```

`run-matrix.sh` repeats this rsync at the start of a Mac-orchestrated run. On VM01 it skips the local tree and rsyncs to VM02/VM03 only.

Preload JSONL lives at `data/preload-1m.jsonl` (1M rows) or `data/preload-5m.jsonl` (5M). If the file is missing, the runner builds it with `syscon-bench write --rows … --seed 1`. Counting a huge file is slow; set `SKIP_PRELOAD_COUNT=1` when the row count is already known.

## Scripts

| Script | Where it runs | Job |
| --- | --- | --- |
| [deploy/phase3/run-matrix.sh](../deploy/phase3/run-matrix.sh) | Mac (default) or VM01 | Full matrix: clear → start engine → preload → smoke or hour → append report |
| [deploy/phase3/run-detached.sh](../deploy/phase3/run-detached.sh) | VM01 | Background wrapper: `runs/<id>/state.json`, `run.log`, `report.md` |
| [deploy/phase3/prometheus.yml.tmpl](../deploy/phase3/prometheus.yml.tmpl) | written onto VM01 | Scrape config; storage host filled in per case |
| [deploy/docker/run.sh](../deploy/docker/run.sh) | one host | Single-VM mock (engine + board together). Not the split Phase 3 path. |
| [deploy/docker/docker-compose.yml](../deploy/docker/docker-compose.yml) | VM01 (board + bench), storage VM (engine + cAdvisor) | Profiles `clickhouse`, `elasticsearch`, `loki`, `victorialogs` |
| [cmd/syscon-bench](../cmd/syscon-bench/main.go) | Mac or bench image | `write`, `preload`, `run`, `report` |
| [docs/crop-phase3-pngs.py](crop-phase3-pngs.py) | Mac | Crop a screenshot to the figure bbox |

Keep the Mac `run-matrix.sh` path. `run-detached.sh` is the extra path when the laptop leaves the LAN.

### `run-matrix.sh` flags

```bash
./deploy/phase3/run-matrix.sh
./deploy/phase3/run-matrix.sh --engine clickhouse --scenario spikes
./deploy/phase3/run-matrix.sh --engine elasticsearch --smoke
./deploy/phase3/run-matrix.sh --dry-run
```

`--smoke` is the 180 s series check only (no official hour, no report append) unless `BENCH_SECONDS` is set.

### Environment

| Variable | Default | Meaning |
| --- | --- | --- |
| `PRELOAD_ROWS` | `1000000` | Gate and `write` size |
| `PRELOAD_FILE` | `data/preload-1m.jsonl` | JSONL on the orchestrator |
| `PRELOAD_HOST_FILE` | `../../data/<basename>` | Compose bind-mount into the bench container |
| `SKIP_PRELOAD_COUNT` | unset | `1` = skip `awk` line count |
| `BENCH_SECONDS` | empty | If set, one recorded run of this length (smoke-length or hour). Empty = 180 s smoke then 3600 s official |
| `REPORT_OUT` | `docs/phase3-report.md` | Markdown appended after a recorded run |
| `COMPOSE_PROJECT` | `syscon-bench` | Docker Compose project for the VM01 board |
| `DASHBOARD_PORT` | `8001` | Leave 8001/9090/3000 if another board is already up; use 8004/9093/3003 for a second project |
| `PROMETHEUS_PORT` | `9090` | |
| `GRAFANA_PORT` | `3000` | |
| `PROM_FILE` | `prometheus.generated.yml` | Written under `deploy/phase3/` on VM01 |
| `PROM_LOCAL_PORT` | `19090` | Mac-only tunnel to Prometheus for `report` |
| `PHASE3_ORCHESTRATOR` | `mac` | `vm01` = generator steps run locally; `REMOTE_DIR` becomes the absolute repo path |
| `PHASE3_GEN_IP` | from SSH/`hostname -I` | Generator IPv4 storage VMs route toward |
| `VM1` `VM2` `VM3` | `VM01` `VM02` `VM03` | Override storage host (e.g. both engines on VM03 if VM02 is down) |
| `HOST_CLICKHOUSE` | `VM2` | SSH host for ClickHouse |
| `HOST_ELASTICSEARCH` | `VM3` | SSH host for Elasticsearch |
| `HOST_LOKI` | `VM2` | SSH host for Loki |
| `HOST_VICTORIALOGS` | `VM3` | SSH host for VictoriaLogs |
| `REMOTE_DIR` | `syscon-bench` | Repo path on the VMs (home-relative for SSH; absolute when orchestrator is VM01) |

Second board example (does not fight the default Grafana on 3000):

```bash
export COMPOSE_PROJECT=syscon-bench-agg
export DASHBOARD_PORT=8004 PROMETHEUS_PORT=9093 GRAFANA_PORT=3003
export PROM_FILE=prometheus.yml
```

### `run-detached.sh` (VM01)

```bash
cd ~/syscon-bench
export PHASE3_ORCHESTRATOR=vm01
export PHASE3_GEN_IP=192.168.100.20
export BENCH_SECONDS=180
export REPORT_OUT=docs/phase3-aggdistinct-spikes-smoke.md
./deploy/phase3/run-detached.sh --engine clickhouse --scenario spikes
./deploy/phase3/run-detached.sh --status
./deploy/phase3/run-detached.sh --follow
./deploy/phase3/run-detached.sh --stop
```

State: `runs/<UTC-id>/state.json`, `run.log`, `report.md`, symlink `runs/current`.

## What one case does

For each selected engine × scenario (`steady` / `spikes`):

1. Confirm free disk ≥ 8 GiB on the storage host.
2. `docker compose … down -v` on VM02 and VM03 (all engine profiles, plus leftover Phase 2 / generator projects).
3. Start only that engine profile + cAdvisor on the storage VM. Wait for ready.
4. Recreate Prometheus / Grafana / dashboard on VM01 for this compose project.
5. `du -sb` the engine data dir (before preload).
6. Preload `PRELOAD_ROWS` from the JSONL via the bench container on the **storage** host (`STORAGE_ENDPOINT` is the docker service name, e.g. `http://clickhouse:8123`).
7. Recorded run: bench container on **VM01** sends ingest + queries to the storage LAN IP.
   - `BENCH_SECONDS` set → that many seconds, then report.
   - else smoke 180 s (Prometheus must show ingest, query, CPU, memory) then official 3600 s and report.
8. `du -sb` after the run. `syscon-bench report` appends a section to `REPORT_OUT`.

Scenario files: `log-generator/scenarios/phase3-<engine>-<steady|spikes>.yaml`.

## Mac orchestrator

From `syscon-bench/` on the laptop. Needs Go, SSH, and a Prometheus tunnel after an official hour (`PROM_LOCAL_PORT`, default 19090).

```bash
cd syscon-bench
export SKIP_PRELOAD_COUNT=1
export PRELOAD_ROWS=1000000
export PRELOAD_FILE="$PWD/data/preload-1m.jsonl"
export REPORT_OUT=docs/phase3-aggdistinct-spikes-smoke.md
export BENCH_SECONDS=180
./deploy/phase3/run-matrix.sh --engine clickhouse --scenario spikes
```

Full eight official hours: omit `--engine`, `--scenario`, and `BENCH_SECONDS` (180 s smoke + 3600 s each).

Grafana: `http://192.168.100.20:3000` (or the `GRAFANA_PORT` you set). Tunnel if needed: `ssh -L 3000:127.0.0.1:3000 VM01`.

## VM01 orchestrator

Use this when the laptop leaves the LAN. The Mac `run-matrix.sh` path stays; this is additional.

```bash
ssh VM01
cd ~/syscon-bench
export PHASE3_ORCHESTRATOR=vm01
export PHASE3_GEN_IP=192.168.100.20
export SKIP_PRELOAD_COUNT=1
export PRELOAD_ROWS=1000000
export PRELOAD_FILE=$HOME/syscon-bench/data/preload-1m.jsonl
export BENCH_SECONDS=180
export REPORT_OUT=docs/phase3-aggdistinct-spikes-smoke.md
export COMPOSE_PROJECT=syscon-bench-agg
export DASHBOARD_PORT=8004 PROMETHEUS_PORT=9093 GRAFANA_PORT=3003
export PROM_FILE=prometheus.yml
nohup ./deploy/phase3/run-matrix.sh --engine elasticsearch --scenario spikes \
  >docs/phase3-aggdistinct-spikes-smoke-console.log 2>&1 &
```

`report` talks to `http://127.0.0.1:$PROMETHEUS_PORT` (no SSH tunnel). `syscon-bench:local` must exist; first compose `--build` on VM01 creates it.

## Reports

`syscon-bench report` appends one `## <engine> / <scenario>` section: preload rows, window, ingest, query avg/p99 (overall and by class), peak mem, CPU, disk before/after/added, ingest timeline.

| File | Contents |
| --- | --- |
| [phase3-report.md](phase3-report.md) | Default `REPORT_OUT` |
| [phase3-full-60mins.md](phase3-full-60mins.md) | CH / ES official hours @5M (VM02) |
| [phase3-full-60mins-vm03.md](phase3-full-60mins-vm03.md) | Loki / VL @1M (VM03) |
| [phase3-full-60mins-vm03-5m.md](phase3-full-60mins-vm03-5m.md) | VL @5M (VM03) |
| [phase3-full-60mins-async-insert.md](phase3-full-60mins-async-insert.md) | CH spikes @5M with `async_insert` |
| [phase3-aggdistinct-smoke.md](phase3-aggdistinct-smoke.md) | 3 min / 1M distinct-uuid aggregation (steady) |
| [phase3-aggdistinct-spikes-smoke.md](phase3-aggdistinct-spikes-smoke.md) | 3 min / 1M spikes, same aggregation |
| [phase3-full-60mins-summary.md](phase3-full-60mins-summary.md) | Cross-engine tables (P99, disk, resources); agg @5M = 1M smoke ×1.5 |
| [phase3-smoke-10mins.md](phase3-smoke-10mins.md) | 10 min / 1M: CH and ES on VM02, VL on VM03; Loki container removed mid-run |
| [phase3-smoke-10mins-summary.md](phase3-smoke-10mins-summary.md) | Cross-engine tables for that 10 min / 1M smoke |

Manual `report` (Mac, after an hour):

```bash
ssh -f -N -L 127.0.0.1:19090:127.0.0.1:9090 VM01
go run ./cmd/syscon-bench report \
  --prom http://127.0.0.1:19090 \
  --engine clickhouse \
  --scenario phase3-clickhouse-spikes \
  --rows 1000000 --start <unix> --end <unix> \
  --disk-used <bytes> --disk-preload <bytes> --disk-before <bytes> \
  --out docs/phase3-report.md
```

## Slide figures

HTML sources and PNGs live in [phase3-png/](phase3-png/). Figures are **cropped diagrams**, not full 1920×1080 slides.

| File | Subject |
| --- | --- |
| `slide-architecture.png` | Generator → storage → compare; log patterns, sizes, scenarios, query mix |
| `slide-async-insert.png` | ClickHouse sync vs `async_insert` latency (spikes @5M) |
| `slide-headline.png` `slide-query.png` `slide-ingest.png` `slide-resources.png` `slide-disk-*.png` | Earlier 60-minute summary charts |

Regenerate from HTML with Chrome, then crop:

```bash
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
HTML=docs/phase3-png/slide-architecture.html
RAW=docs/phase3-png/slide-architecture-raw.png
OUT=docs/phase3-png/slide-architecture.png

"$CHROME" --headless=new --disable-gpu --hide-scrollbars \
  --window-size=1500,1200 \
  --default-background-color=00000000 \
  --screenshot="$RAW" \
  "file://$PWD/$HTML"

python3 docs/crop-phase3-pngs.py "$RAW" 8 10
cp "$RAW" "$OUT"
rm -f "$RAW"
```

Edit the `.html` sibling, re-export, crop. White background matches drop-in slide figures.

## Failures seen in this lab

- **VM02 SSH banner timeout** while the VM is pingable: storage for CH/Loki is stuck. Override `VM2=VM03` only as a fallback; CH then shares VM03 with ES/VL.
- **`cat > syscon-bench/deploy/phase3/prometheus.yml` not found** on VM01: `PHASE3_ORCHESTRATOR=vm01` was set but `REMOTE_DIR` stayed relative. The runner now sets `REMOTE_DIR` to the absolute repo path in that mode.
- **VM01 cannot SSH to VM02/VM03**: missing key in `authorized_keys` or no `Host VM02` in VM01 `~/.ssh/config`.
- **Compose `CH_USER` / `STORAGE_ENDPOINT` on `down`**: leftover compose files expecting those env vars. `down` is `|| true`; the case still continues if the engine then starts cleanly.
- **Loki `Stored()` EOF / query deadlines** under 1M–5M distinct-uuid: preload may still succeed (`rows_source=pushed_estimate`). Treat query numbers as missing, not as a fair p99.
- **Port clash on VM01**: default board already holds 8001/9090/3000. Use a second `COMPOSE_PROJECT` and ports, or stop the old stack.
