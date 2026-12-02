# Phase 3 — benchmarking summary

ClickHouse, Elasticsearch, Loki, and VictoriaLogs. One engine at a time. Steady is 20 events/s. Spikes keep that base and raise two 10-minute windows to 200 events/s. Queries are 20/s: 25% token search, 25% exact, 25% filter, 25% aggregation.

Guardrail: only Elasticsearch has full-text, an inverted index on `message` (`match_only_text`, read with a `term` query). The client still sends that class to every engine under the label `fulltext`. ClickHouse runs `hasToken` on a column skip index, Loki runs a substring filter (`|=`), and VictoriaLogs runs a word filter. In the tables that class is token search. The full-text numbers are the Elasticsearch cells.

## Result

Query p99 is the client histogram over the hour, in milliseconds. ClickHouse and Elasticsearch are the 5,000,000-row hours on VM02. Loki is the 1,000,000-row hour on VM03. VictoriaLogs has both.

| Engine | Preload | Steady | Spikes | Token search | Exact | Filter |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| ClickHouse | 5,000,000 | 94.8 | 94.9 | 37.9 / 41.4 | 99.9 / 123.4 | 24.5 / 24.6 |
| Elasticsearch | 5,000,000 | 75.0 | 99.6 | 92.4 / 160.5 | 75.3 / 99.6 | 7.0 / 19.8 |
| Loki | 1,000,000 | 93.5 | 94.5 | 35.8 / 41.0 | 99.5 / 113.1 | 24.1 / 24.6 |
| VictoriaLogs | 5,000,000 | 373 | 477 | 496 / 819 | 345 / 462 | 99.0 / 225 |
| VictoriaLogs | 1,000,000 | 74.7 | 99.6 | 92.1 / 161.3 | 75.5 / 99.6 | 7.6 / 19.6 |

Token search, exact, and filter are steady / spikes. The Elasticsearch token-search cells are the full-text numbers.

Hour aggregation p99, `sum(length(message))` over 60 seconds, same runs:

| Engine | Preload | Steady | Spikes |
| --- | ---: | ---: | ---: |
| ClickHouse | 5,000,000 | 24.7 | 37.4 |
| Elasticsearch | 5,000,000 | 42.3 | 108.5 |
| Loki | 1,000,000 | 24.6 | 37.6 |
| VictoriaLogs | 5,000,000 | 23.9 | 40.7 |
| VictoriaLogs | 1,000,000 | 44.0 | 102.7 |

Distinct `uuid` aggregation. 3-minute smoke at 1,000,000 rows.

| Engine | Implementation | 1M avg | 1M p99 | 5M avg | 5M p99 |
| --- | --- | ---: | ---: | ---: | ---: |
| ClickHouse | `uniq(uuid)` | 42.3 ms | 99.3 ms | 63.4 ms | 149 ms |
| Elasticsearch | `cardinality` | 34.8 ms | 242 ms | 52.2 ms | 363 ms |
| Loki | — | — | — | — | — |
| VictoriaLogs | `count_uniq(uuid)` | 11.1 s | 29.8 s | 16.7 s | 44.7 s |

Spikes smoke, same aggregation, 1,000,000 rows: Elasticsearch p99 243 ms, VictoriaLogs p99 29.8 s.

Peak CPU is cores. Peak memory is process resident memory; Elasticsearch is JVM heap plus non-heap. Disk is `du -sb` of the data directory, decimal GB. ClickHouse and Elasticsearch steady CPU and memory are the 5-minute smoke; the hour series was empty. VictoriaLogs spikes memory at 1,000,000 rows had no series. Loki is crashed at 5,000,000 and we have to increase the time-out from client and run the 5,000,000 preload test on separated machine.

| Engine | Preload | Steady CPU | Spikes CPU | Steady mem | Spikes mem | Steady disk | Spikes disk |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| ClickHouse | 5,000,000 | 0.90 | 0.67 | 1.34 GB | 1.32 GB | 1.70 GB | 2.00 GB |
| Elasticsearch | 5,000,000 | 0.46 | 0.84 | 0.66 GB | 0.66 GB | 1.48 GB | 1.54 GB |
| Loki | 1,000,000 | 3.63 | 3.61 | 8.36 GB | 9.38 GB | 0.37 GB | 0.47 GB |
| VictoriaLogs | 5,000,000 | 2.40 | 2.60 | 0.39 GB | 0.42 GB | 0.53 GB | 0.56 GB |
| VictoriaLogs | 1,000,000 | 1.65 | 0.68 | 0.19 GB | — | 0.18 GB | 0.23 GB |

ClickHouse spikes at 5,000,000 rows with `async_insert`:

| Mode | p99 | Token search | Exact | Filter | CPU | Mem | Disk |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| sync | 94.9 ms | 41.4 ms | 123.4 ms | 24.6 ms | 0.67 | 1.32 GB | 2.00 GB |
| async_insert | 92.8 ms | 33.8 ms | 99.1 ms | 23.6 ms | 1.02 | 1.48 GB | 2.02 GB |

![Query p99 by class](phase3-png/slide-query.png)

![Peak CPU and memory](phase3-png/slide-resources.png)

![Disk, measured](phase3-png/slide-disk-measured.png)

![Ingest timeline](phase3-png/slide-ingest.png)

![60-minute headline](phase3-png/slide-headline.png)

![ClickHouse sync vs async_insert](phase3-png/slide-async-insert.png)

The query, resource, disk, ingest, and headline figures are the earlier board: ClickHouse and Elasticsearch at 5,000,000 rows, Loki and VictoriaLogs at 1,000,000, aggregation = `sum(length(message))`. VictoriaLogs at 5,000,000 and the distinct-uuid smoke are in the tables above.

Reports:

- Cross-engine tables: [phase3-full-60mins-summary.md](phase3-full-60mins-summary.md)
- ClickHouse and Elasticsearch, 5,000,000, 60 minutes: [phase3-full-60mins.md](phase3-full-60mins.md)
- Loki and VictoriaLogs, 1,000,000, 60 minutes: [phase3-full-60mins-vm03.md](phase3-full-60mins-vm03.md)
- VictoriaLogs, 5,000,000, 60 minutes: [phase3-full-60mins-vm03-5m.md](phase3-full-60mins-vm03-5m.md)
- ClickHouse `async_insert`, spikes, 5,000,000: [phase3-full-60mins-async-insert.md](phase3-full-60mins-async-insert.md)
- Distinct-uuid smoke: [phase3-aggdistinct-smoke.md](phase3-aggdistinct-smoke.md), spikes: [phase3-aggdistinct-spikes-smoke.md](phase3-aggdistinct-spikes-smoke.md)
- 5-minute smoke (ClickHouse and Elasticsearch steady CPU and memory): [phase3-smoke-full-5mins.md](phase3-smoke-full-5mins.md)

## Architecture

The generator on VM01 emits the logs and runs the query mix. One storage engine runs at a time. Prometheus on VM01 scrapes ingest, latency, CPU, and memory. The report compares latency, CPU, memory, disk, and ingest under steady and spikes.

![Architecture, event log, scenarios, query mix](phase3-png/slide-architecture.png)

- Workload and engines: [phase3.md](phase3.md)
- Figure source: [phase3-png/slide-architecture.html](phase3-png/slide-architecture.html)

| Engine | Layout used in the bench |
| --- | --- |
| ClickHouse | Columnar MergeTree. Order `(service, time, uuid)`. `hasToken` skip index on `message`. |
| Elasticsearch | `logsdb` data stream. Keyword fields. Full-text inverted index on `message` (`match_only_text`). |
| Loki | Labels `job`, `service`, `severity`, `component`. |
| VictoriaLogs | Stream fields `service`, `component`, `log-severity`. |

Images: ClickHouse `26.2`, Elasticsearch 9.x `logsdb`, Loki `3.5.x`, VictoriaLogs current.

## Log event

One JSON record, about 561 bytes on average. `message` length is drawn uniformly from 100 bytes to 200 KB, then padded or truncated. The first 64 bytes keep `service` and severity.

| Field | Type |
| --- | --- |
| `message` | string |
| `uuid` | string |
| `instance-id` | string |
| `ip-address` | string |
| `host-name` | string |
| `log-severity` | `info` or `error` |
| `status-code` | int |
| `component` | string |
| `trace-id` | 32 hex digits |
| `version` | string |
| `service` | string |
| `time` | UTC, millisecond |
| `jira-id` | string |
| `group-id` | string |
| `external-01` | string |
| `external-02` | string |
| `external-03` | string |
| `binary-field` | binary |

`message` body:

| Format | Share | Example |
| --- | ---: | --- |
| json | 60% | `{"sev":"info","service":"checkout","component":"api","msg":"request completed"}` |
| access | 10% | `10.0.0.10 - checkout info [02/Nov/2026:11:24:00 +0000] "GET /v1/checkout HTTP/1.1" 200` |
| text | 10% | `checkout info request completed component api` |
| logfmt | 10% | `service=checkout component=api severity=info status=200 msg="request completed"` |
| stacktrace | 5% | `checkout info exception timeout` plus a frame |
| audit | 5% | `audit checkout info service=checkout actor=instance-0000 action=access result=200` |

Source of `service` / `component`, drawn separately from the format: application 60%, web 20%, platform 10%, data 10%. About 1,000 identities.

The event panel is the lower left of the architecture figure above.

- Schema and formats: [contract.md](contract.md) §5 and §6
- Same field list on the hour report: [phase3-report.md](phase3-report.md)

## Setup

Three Ubuntu VMs on `192.168.100.0/24`. SSH port 2222, user `thinhnd`. One engine per case. Before each case the runner stops the databases on both storage VMs and deletes their data volumes.

| Host | Address | Role | Size used in the later hours |
| --- | --- | --- | --- |
| VM01 | 192.168.100.20 | Generator, Prometheus, Grafana | 16 CPU, 32 GB, 56 GB disk |
| VM02 | 192.168.100.21 | ClickHouse or Loki | 16 CPU, 32 GB, 56 GB disk |
| VM03 | 192.168.100.22 | Elasticsearch or VictoriaLogs | 16 CPU, 32 GB, 56 GB disk |

| Engine | Endpoint |
| --- | --- |
| ClickHouse | `:8123` |
| Elasticsearch | `:9200` |
| Loki | `:3100` |
| VictoriaLogs | `:9428` |

Runner: [deploy/phase3/run-matrix.sh](../deploy/phase3/run-matrix.sh). Detached on VM01: [deploy/phase3/run-detached.sh](../deploy/phase3/run-detached.sh).

- Hosts, SSH, scripts, report files, slide export: [phase3-setup-benchmark.md](phase3-setup-benchmark.md)
- Workload contract: [phase3.md](phase3.md)

## ClickHouse vs Elasticsearch, columnar

Both hours are 5,000,000 preload rows on VM02, default settings, same file and same query mix.

ClickHouse stores each field as a MergeTree column. Low-cardinality strings (`host-name`, `log-severity`, `component`, `version`, `service`, `group-id`, `external-*`) use `LowCardinality`. The table is partitioned by day and ordered by `(service, time, uuid)`. `message` has a `hasToken` skip index (`splitByNonAlpha`).

Elasticsearch `logsdb` stores the stream sorted by `host.name`, then `@timestamp` descending. Field values sit in keyword, integer, and date columns. `message` is the full-text field: `match_only_text`, pattern tokenizer on non-alphanumeric characters, read with a `term` query. One shard, zero replicas, refresh 1 second.

| | ClickHouse | Elasticsearch |
| --- | ---: | ---: |
| Steady query avg | 42.2 ms | 12.8 ms |
| Spikes query avg | 28.9 ms | 18.1 ms |
| Steady p99 | 94.8 ms | 75.0 ms |
| Spikes p99 | 94.9 ms | 99.6 ms |
| Token search p99, steady / spikes | 37.9 / 41.4 ms (`hasToken`) | 92.4 / 160.5 ms (full-text) |
| Exact p99, steady / spikes | 99.9 / 123.4 ms | 75.3 / 99.6 ms |
| Filter p99, steady / spikes | 24.5 / 24.6 ms | 7.0 / 19.8 ms |
| Hour aggregation p99, steady / spikes | 24.7 / 37.4 ms | 42.3 / 108.5 ms |
| Distinct `uuid` p99, 1M smoke | 99.3 ms (`uniq`) | 242 ms (`cardinality`) |
| Distinct `uuid` p99, 5M | 149 ms | 363 ms |
| Steady CPU / mem | 0.90 / 1.34 GB | 0.46 / 0.66 GB |
| Spikes CPU / mem | 0.67 / 1.32 GB | 0.84 / 0.66 GB |
| Steady disk | 1.70 GB | 1.48 GB |
| Spikes disk | 2.00 GB | 1.54 GB |

ClickHouse `hasToken` p99 stays at 41.4 ms on spikes, and filter p99 stays at 24.6 ms. Exact match is the slow ClickHouse class (123.4 ms on spikes); the sort key is `service`, `time`, `uuid`. Elasticsearch full-text p99 is 92.4 ms steady and 160.5 ms on spikes. Elasticsearch filter p99 is 7.0 ms steady and 19.8 ms on spikes. Steady overall p99 is 75.0 ms on Elasticsearch and 94.8 ms on ClickHouse. Distinct-count p99 at 1,000,000 rows is 99.3 ms for ClickHouse `uniq` and 242 ms for Elasticsearch `cardinality`. Spikes memory is 1.32 GB on ClickHouse and 0.66 GB on Elasticsearch. Spikes disk is 2.00 GB on ClickHouse and 1.54 GB on Elasticsearch.

- ClickHouse table: [internal/storage/clickhouse.go](../internal/storage/clickhouse.go)
- Elasticsearch `logsdb` template: [internal/storage/elasticsearch.go](../internal/storage/elasticsearch.go)
- Hours: [phase3-full-60mins.md](phase3-full-60mins.md)
