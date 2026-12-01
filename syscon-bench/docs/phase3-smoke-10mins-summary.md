# Phase 3 — 10-minute smoke summary

1M preload, 600s recorded run. ClickHouse and Elasticsearch on VM02. Loki and VictoriaLogs on VM03. Generator on VM01. Source: [phase3-smoke-10mins.md](phase3-smoke-10mins.md).

**Aggregation:** approximate distinct `uuid` — CH `uniq`, ES `cardinality` (HLL), VL `count_uniq`, Loki `count(sum by (uuid) …)`.

Loki steady preloaded 1,000,000 rows (data dir 0.35 GB). About 20 seconds into the 600s run the VM02 matrix removed the container, so there is no query, CPU, or memory sample and spikes did not run. Table cells for that case are `—`.

## Query p99

### Steady

| Engine | Host | Overall | Full-text | Exact | Filter | Aggregation |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| ClickHouse | VM02 | 49.1 ms | 10.0 ms | 24.7 ms | 10.0 ms | 49.8 ms |
| Elasticsearch | VM02 | 217 ms | 7.1 ms | 8.2 ms | 9.9 ms | 242 ms |
| Loki | VM03 | — | — | — | — | — |
| VictoriaLogs | VM03 | 29.8 s | 29.8 s | 29.8 s | 29.8 s | 29.8 s |

### Spikes

| Engine | Host | Overall | Full-text | Exact | Filter | Aggregation |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| ClickHouse | VM02 | 49.1 ms | 10.0 ms | 24.7 ms | 10.0 ms | 49.9 ms |
| Elasticsearch | VM02 | 217 ms | 7.0 ms | 6.5 ms | 8.0 ms | 242 ms |
| Loki | VM03 | — | — | — | — | — |
| VictoriaLogs | VM03 | 29.8 s | 29.8 s | 29.8 s | 29.8 s | 29.8 s |

## Query avg

### Steady

| Engine | Host | Overall | Full-text | Exact | Filter | Aggregation |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| ClickHouse | VM02 | 14.1 ms | 6.5 ms | 8.7 ms | 6.2 ms | 34.9 ms |
| Elasticsearch | VM02 | 10.2 ms | 2.1 ms | 2.1 ms | 2.7 ms | 34.3 ms |
| Loki | VM03 | — | — | — | — | — |
| VictoriaLogs | VM03 | 10.5 s | 10.3 s | 10.3 s | 10.1 s | 11.2 s |

### Spikes

| Engine | Host | Overall | Full-text | Exact | Filter | Aggregation |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| ClickHouse | VM02 | 14.1 ms | 6.6 ms | 8.9 ms | 6.2 ms | 35.7 ms |
| Elasticsearch | VM02 | 10.1 ms | 2.3 ms | 2.3 ms | 2.9 ms | 33.5 ms |
| Loki | VM03 | — | — | — | — | — |
| VictoriaLogs | VM03 | 10.5 s | 10.3 s | 10.3 s | 10.2 s | 11.2 s |

## Ingest

The generator schedule is the same for every engine. Steady sits near 20 events/s. Spikes average about 80 events/s and peak near 218 events/s.

| Engine | Host | Steady (events/s) | Spikes (events/s) |
| --- | --- | ---: | ---: |
| ClickHouse | VM02 | 20.4 | 80.3 |
| Elasticsearch | VM02 | 19.3 | 80.3 |
| Loki | VM03 | — | — |
| VictoriaLogs | VM03 | 19.3 | 80.3 |

## Disk and resources

Disk is the engine data directory after the run. Added is that size minus the empty directory before preload.

| Engine | Host | Steady disk | Spikes disk | Steady mem | Spikes mem | Steady CPU | Spikes CPU |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| ClickHouse | VM02 | 0.98 GB | 0.62 GB | 1.37 GB | 1.40 GB | 1.07 | 1.13 |
| Elasticsearch | VM02 | 0.30 GB | 0.31 GB | 0.66 GB | 0.66 GB | 0.87 | 0.93 |
| Loki | VM03 | — | — | — | — | — | — |
| VictoriaLogs | VM03 | 0.16 GB | 0.18 GB | 1.70 GB | 1.56 GB | 3.65 | 3.64 |

After preload, before the 10 minutes: ClickHouse 0.71 GB, Elasticsearch 0.54 GB (steady) / 0.56 GB (spikes), Loki 0.35 GB (steady only), VictoriaLogs 0.16 GB.

## Brief read

**ClickHouse** ran on VM02 and has the best overall p99 (49 ms). Aggregation p99 stays about 50 ms. Full-text, exact, and filter p99 are 10–25 ms. Memory is about 1.4 GB.

**Elasticsearch** ran on VM02. It is fastest on full-text, exact, and filter (p99 under 10 ms) and uses the least memory (0.66 GB) and CPU (under 1 core). Overall p99 is 217 ms because aggregation p99 is 242 ms.

**VictoriaLogs** ran on VM03. It is smallest on disk (0.16–0.18 GB). Queries are not in the same range: average about 10 s, p99 flat at 29.8 s for every class. CPU is about 3.6 cores and memory about 1.6 GB.

**Loki** ran on VM03, same host as VictoriaLogs. It has no latency row. Preload of 1M rows succeeded and the data directory was 0.35 GB. About 20 seconds into steady, the VM02 matrix finished Elasticsearch and deleted the Loki container on VM03. Ingest then returned `500 empty ring`, and port 3100 refused connections (400 accepted, 11,600 failed, out of 12,000 scheduled). Spikes were not run. This was the other runner removing the container, not Loki crashing or rejecting the preload.

## Caveats

- Each case is 10 minutes after a 1M preload, not an official hour and not 5M.
- ClickHouse spikes disk (0.62 GB) is smaller than ClickHouse steady (0.98 GB) in this run.
- VictoriaLogs p99 is the same 29.8 s on every query class, which is a ceiling rather than a class-by-class tail.
- Loki preload overlapped the last two minutes of Elasticsearch spikes. The Elasticsearch spikes section was still recorded.
- After that section, the VM02 matrix cleared VM03 (`syscon-bench-loki-1` Stopping / Removed at 14:51 UTC). Loki answered `500 empty ring` at 14:51:09, then port 3100 returned connection refused at 14:51:20. The guard that was meant to stop the VM02 matrix fired at 14:51:23, after the container was already gone.
