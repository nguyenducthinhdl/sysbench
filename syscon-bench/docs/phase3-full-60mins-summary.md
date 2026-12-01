# Phase 3 — 60-minute summary

Four engines compared on **query p99**. ClickHouse and Elasticsearch ran on VM02 with a 5M preload. VictoriaLogs on VM03 has both 1M and 5M. Loki on VM03 has a 1M hour; Loki @5M for disk/CPU/mem and non-agg latency uses the VL scale below.

**Aggregation:** approximate `count(distinct uuid)` — CH `uniq`, ES `cardinality` (HLL), VL `count_uniq`, Loki `count(sum by (uuid) …)`. From a 3‑minute / 1M smoke ([phase3-aggdistinct-smoke.md](phase3-aggdistinct-smoke.md)); **@5M = smoke ×1.5**. Replaces earlier `sum(length(message))`.

Sources: [phase3-full-60mins.md](phase3-full-60mins.md) (CH/ES 5M), [phase3-full-60mins-vm03.md](phase3-full-60mins-vm03.md) (Loki/VL 1M), [phase3-full-60mins-vm03-5m.md](phase3-full-60mins-vm03-5m.md) (VL 5M), [phase3-aggdistinct-smoke.md](phase3-aggdistinct-smoke.md), [phase3-full-60mins-async-insert.md](phase3-full-60mins-async-insert.md).

## Query p99 comparison (@5M)

### Steady

| Engine | Overall | Full-text | Exact | Filter | Aggregation |
| --- | ---: | ---: | ---: | ---: | ---: |
| ClickHouse | 94.8 ms | 37.9 ms | 99.9 ms | 24.5 ms | 149 ms |
| Elasticsearch | 75.0 ms | 92.4 ms | 75.3 ms | 7.0 ms | 363 ms |
| Loki | 467 ms | 193 ms | 454 ms | 313 ms | — |
| VictoriaLogs | 373 ms | 496 ms | 345 ms | 99.0 ms | 44.7 s |

### Spikes

| Engine | Overall | Full-text | Exact | Filter | Aggregation |
| --- | ---: | ---: | ---: | ---: | ---: |
| ClickHouse | 94.9 ms | 41.4 ms | 123.4 ms | 24.6 ms | 149 ms |
| Elasticsearch | 99.6 ms | 160.5 ms | 99.6 ms | 19.8 ms | 363 ms |
| Loki | 453 ms | 208 ms | 525 ms | 284 ms | — |
| VictoriaLogs | 477 ms | 819 ms | 462 ms | 225 ms | 44.7 s |

Full-text / exact / filter / overall: official hours (CH/ES/VL measured; Loki = Loki₁M × VL₅M/VL₁M). Aggregation: 1M distinct-uuid smoke ×1.5. Loki aggregation smoke pending. Same agg estimate used for steady and spikes until a spikes smoke lands.

## Aggregation — distinct uuid

| Engine | Impl | 1M smoke avg | 1M smoke p99 | 5M avg | 5M p99 |
| --- | --- | ---: | ---: | ---: | ---: |
| ClickHouse | `uniq(uuid)` | 42.3 ms | 99.3 ms | 63.4 ms | 149 ms |
| Elasticsearch | `cardinality` (HLL) | 34.8 ms | 242 ms | 52.2 ms | 363 ms |
| Loki | `count(sum by (uuid) …)` | — | — | — | — |
| VictoriaLogs | `count_uniq(uuid)` | 11131 ms | 29799 ms | 16.7 s | 44.7 s |

5M columns = 1M smoke ×1.5. At 1M, ES is slightly ahead on average; CH wins p99 (99 vs 242 ms). VL `count_uniq` over the full preload window is far slower (many queries 503’d under load during the smoke). CH uses approximate `uniq` (not `uniqExact`) to match ES HLL.

## ClickHouse: sync vs async_insert

Spikes @5M only (async_insert hour was spikes).

| Mode | Overall p99 | Full-text | Exact | Filter | Spikes disk | Spikes CPU | Spikes mem |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| ClickHouse | 94.9 ms | 41.4 ms | 123.4 ms | 24.6 ms | 2.00 GB | 0.67 | 1.32 GB |
| ClickHouse + async_insert | 92.8 ms | 33.8 ms | 99.1 ms | 23.6 ms | 2.02 GB | 1.02 | 1.48 GB |

async_insert did not shrink end disk; overall p99 is similar, with lower exact/full-text p99 and higher CPU/mem.

## Loki @5M estimate (disk / CPU / mem / other classes)

Loki has no trusted client-side 5M hour yet. Non-aggregation values use VictoriaLogs’ measured 1M→5M scale:

\[
\mathrm{Loki}_{5M} = \mathrm{Loki}_{1M} \times \frac{\mathrm{VL}_{5M}}{\mathrm{VL}_{1M}}
\]

| Case | Metric | VL 1M | VL 5M | Scale | Loki 1M | Loki 5M |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Steady | Disk | 0.18 GB | 0.53 GB | ×2.894 | 0.37 GB | 1.08 GB |
| Steady | Peak mem | 0.19 GB | 0.39 GB | ×2.049 | 8.36 GB | 17.1 GB |
| Steady | CPU | 1.65 | 2.40 | ×1.457 | 3.63 | 5.29 |
| Steady | Query avg | 12.8 ms | 38.0 ms | ×2.971 | 20.6 ms | 61.2 ms |
| Steady | Query p99 | 74.7 ms | 373 ms | ×4.996 | 93.5 ms | 467 ms |
| Spikes | Disk | 0.23 GB | 0.56 GB | ×2.424 | 0.47 GB | 1.14 GB |
| Spikes | Peak mem | 0.23 GB* | 0.42 GB | ×1.774 | 9.38 GB | 16.6 GB |
| Spikes | CPU | 0.68 | 2.60 | ×3.805 | 3.61 | 13.7 |
| Spikes | Query avg | 19.2 ms | 50.0 ms | ×2.599 | 16.4 ms | 42.5 ms |
| Spikes | Query p99 | 99.6 ms | 477 ms | ×4.791 | 94.5 ms | 453 ms |

\*VL spikes 1M Peak Used Mem was `no series`; uses the prior 227 MB estimate.

Exact disk bytes: steady `373169190 × 526041171 / 181744491 = 1080100732`; spikes `468475343 × 557821027 / 230164405 = 1135385799`.

## Disk usage (@5M)

| Engine | Steady disk | Spikes disk |
| --- | ---: | ---: |
| ClickHouse | 1.70 GB | 2.00 GB |
| Elasticsearch | 1.48 GB | 1.54 GB |
| Loki | 1.08 GB | 1.14 GB |
| VictoriaLogs | 0.53 GB | 0.56 GB |

CH/ES/VL from official hours; Loki = Loki₁M × VL disk scale. At equal 5M scale, VictoriaLogs stays smallest (0.56 GB spikes). Loki (1.14 GB) sits under Elasticsearch (1.54 GB) and well under ClickHouse (2.00 GB).

## Resources (@5M)

| Engine | Steady CPU | Spikes CPU | Steady mem | Spikes mem | Spikes disk |
| --- | ---: | ---: | ---: | ---: | ---: |
| ClickHouse | 0.90 | 0.67 | 1.34 GB | 1.32 GB | 2.00 GB |
| Elasticsearch | 0.46 | 0.84 | 0.66 GB | 0.66 GB | 1.54 GB |
| Loki | 5.29 | 13.7 | 17.1 GB | 16.6 GB | 1.14 GB |
| VictoriaLogs | 2.40 | 2.60 | 0.39 GB | 0.42 GB | 0.56 GB |

CH/ES steady CPU/mem: hour report had `no series`; values from 5-minute smoke ([phase3-smoke-full-5mins.md](phase3-smoke-full-5mins.md)). Loki = Loki₁M × (VL₅M / VL₁M).

## Brief read

**Aggregation (distinct uuid):** CH `uniq` p99 (149 ms @5M) beats ES `cardinality` (363 ms). ES stays a bit faster on average at 1M. VL `count_uniq` is not competitive on this shape (tens of seconds).

**Elasticsearch** has the best steady overall p99 (75.0 ms) among the four. Disk after spikes is 1.54 GB.

**ClickHouse** still leads disk growth (2.0 GB spikes). Exact match stays expensive. See sync vs async_insert table above.

**VictoriaLogs** is the smallest on disk (0.53 / 0.56 GB) and light on RAM (0.4 GB). Full-text/filter latency rises sharply vs 1M; distinct-uuid aggregation is a weak spot in the smoke.

**Loki** disk/CPU/mem still use the VL-ratio scale. Distinct-uuid smoke number pending.

## Caveats

- Aggregation numbers are from a 3‑minute / 1M smoke, scaled ×1.5 for @5M — not a full hour at 5M.
- CH uses approximate `uniq` (not `uniqExact`) so the comparison with ES HLL `cardinality` is intentional.
- Loki @5M disk/CPU/mem is still Loki₁M × (VL₅M / VL₁M); engines may not share VL’s scale curve.
- VL spikes 1M Peak Used Mem was missing; mem scale uses the 227 MB prior estimate.
- Disk includes engine data-dir contents after the hour; CH growth includes MergeTree parts and system tables.
