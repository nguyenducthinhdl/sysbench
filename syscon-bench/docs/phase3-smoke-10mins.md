# Phase 3 report

1M preload, 600s recorded run on VM01. ClickHouse and Elasticsearch on VM02. Loki and VictoriaLogs on VM03.

Loki steady preloaded 1,000,000 rows and the 600s run had just started. The VM02 matrix then finished Elasticsearch and ran `docker compose down -v` on VM03, which stopped and removed `syscon-bench-loki-1`. Ingest then returned `empty ring`, and port 3100 refused connections (400 accepted, 11,600 failed). No section was written, and Loki spikes did not run.

## clickhouse / phase3-clickhouse-steady

- Preload rows: 1000000
- Window: 2026-11-26T14:04:10Z to 2026-11-26T14:14:12Z
- ingest (events/s): 20.406779661016948
- query avg (ms): 14.087
- query avg full-text (ms): 6.495
- query avg exact (ms): 8.717
- query avg filter (ms): 6.164
- query avg aggregation (ms): 34.875
- query p95 (ms): 45.072
- query p99 (ms): 49.071
- query p99 full-text (ms): 9.962
- query p99 exact (ms): 24.661
- query p99 filter (ms): 9.953
- query p99 aggregation (ms): 49.819
- Peak Used Mem (bytes): 1368580096
- CPU Usage (cores): 1.072
- After Preload Disk size (bytes): 712992879
- Disk Storage (bytes): 982959473
- Disk added (bytes): 981804191

### Ingest timeline

| time | events/s |
| --- | ---: |
| 2026-11-26T14:05:10Z | 11.12 |
| 2026-11-26T14:06:10Z | 16.36 |
| 2026-11-26T14:07:10Z | 16.36 |
| 2026-11-26T14:08:10Z | 16.36 |
| 2026-11-26T14:09:10Z | 16.36 |
| 2026-11-26T14:10:10Z | 16.36 |
| 2026-11-26T14:11:10Z | 16.36 |
| 2026-11-26T14:12:10Z | 16.36 |
| 2026-11-26T14:13:10Z | 16.36 |
| 2026-11-26T14:14:10Z | 16.36 |


## clickhouse / phase3-clickhouse-spikes

- Preload rows: 1000000
- Window: 2026-11-26T14:16:10Z to 2026-11-26T14:26:12Z
- ingest (events/s): 80.33898305084746
- query avg (ms): 14.107
- query avg full-text (ms): 6.614
- query avg exact (ms): 8.925
- query avg filter (ms): 6.197
- query avg aggregation (ms): 35.722
- query p95 (ms): 44.932
- query p99 (ms): 49.119
- query p99 full-text (ms): 9.957
- query p99 exact (ms): 24.684
- query p99 filter (ms): 9.952
- query p99 aggregation (ms): 49.914
- Peak Used Mem (bytes): 1400569856
- CPU Usage (cores): 1.133
- After Preload Disk size (bytes): 712970536
- Disk Storage (bytes): 623681232
- Disk added (bytes): 622528003

### Ingest timeline

| time | events/s |
| --- | ---: |
| 2026-11-26T14:17:10Z | 12.00 |
| 2026-11-26T14:18:10Z | 21.82 |
| 2026-11-26T14:19:10Z | 67.65 |
| 2026-11-26T14:20:10Z | 218.18 |
| 2026-11-26T14:21:10Z | 106.89 |
| 2026-11-26T14:22:10Z | 21.82 |
| 2026-11-26T14:23:10Z | 34.93 |
| 2026-11-26T14:24:10Z | 218.18 |
| 2026-11-26T14:25:10Z | 139.62 |
| 2026-11-26T14:26:10Z | 21.82 |


## elasticsearch / phase3-elasticsearch-steady

- Preload rows: 1000000
- Window: 2026-11-26T14:28:38Z to 2026-11-26T14:38:40Z
- ingest (events/s): 19.322033898305083
- query avg (ms): 10.184
- query avg full-text (ms): 2.148
- query avg exact (ms): 2.146
- query avg filter (ms): 2.678
- query avg aggregation (ms): 34.349
- query p95 (ms): 83.577
- query p99 (ms): 217.429
- query p99 full-text (ms): 7.100
- query p99 exact (ms): 8.183
- query p99 filter (ms): 9.910
- query p99 aggregation (ms): 242.006
- Peak Used Mem (bytes): 658121016
- CPU Usage (cores): 0.865
- After Preload Disk size (bytes): 543021618
- Disk Storage (bytes): 299230487
- Disk added (bytes): 299132318

### Ingest timeline

| time | events/s |
| --- | ---: |
| 2026-11-26T14:29:38Z | 10.72 |
| 2026-11-26T14:30:38Z | 16.36 |
| 2026-11-26T14:31:38Z | 16.36 |
| 2026-11-26T14:32:38Z | 16.36 |
| 2026-11-26T14:33:38Z | 16.36 |
| 2026-11-26T14:34:38Z | 16.36 |
| 2026-11-26T14:35:38Z | 16.36 |
| 2026-11-26T14:36:38Z | 16.36 |
| 2026-11-26T14:37:38Z | 16.36 |
| 2026-11-26T14:38:38Z | 16.36 |


## elasticsearch / phase3-elasticsearch-spikes

- Preload rows: 1000000
- Window: 2026-11-26T14:41:00Z to 2026-11-26T14:51:02Z
- ingest (events/s): 80.33898305084746
- query avg (ms): 10.070
- query avg full-text (ms): 2.304
- query avg exact (ms): 2.256
- query avg filter (ms): 2.871
- query avg aggregation (ms): 33.500
- query p95 (ms): 82.963
- query p99 (ms): 217.366
- query p99 full-text (ms): 6.968
- query p99 exact (ms): 6.538
- query p99 filter (ms): 8.039
- query p99 aggregation (ms): 242.013
- Peak Used Mem (bytes): 656361128
- CPU Usage (cores): 0.926
- After Preload Disk size (bytes): 563683967
- Disk Storage (bytes): 308290043
- Disk added (bytes): 308229507

### Ingest timeline

| time | events/s |
| --- | ---: |
| 2026-11-26T14:42:00Z | 11.87 |
| 2026-11-26T14:43:00Z | 21.82 |
| 2026-11-26T14:44:00Z | 67.65 |
| 2026-11-26T14:45:00Z | 218.18 |
| 2026-11-26T14:46:00Z | 106.89 |
| 2026-11-26T14:47:00Z | 21.82 |
| 2026-11-26T14:48:00Z | 34.93 |
| 2026-11-26T14:49:00Z | 218.18 |
| 2026-11-26T14:50:00Z | 139.62 |
| 2026-11-26T14:51:00Z | 21.82 |


## victorialogs / phase3-victorialogs-steady

- Preload rows: 1000000
- Window: 2026-11-26T15:01:45Z to 2026-11-26T15:11:58Z
- ingest (events/s): 19.322033898305083
- query avg (ms): 10465.912
- query avg full-text (ms): 10270.599
- query avg exact (ms): 10254.819
- query avg filter (ms): 10134.424
- query avg aggregation (ms): 11227.967
- query p95 (ms): 28984.364
- query p99 (ms): 29796.873
- query p99 full-text (ms): 29799.440
- query p99 exact (ms): 29799.583
- query p99 filter (ms): 29788.109
- query p99 aggregation (ms): 29799.928
- Peak Used Mem (bytes): 1702363136
- CPU Usage (cores): 3.653
- After Preload Disk size (bytes): 158296118
- Disk Storage (bytes): 163024869
- Disk added (bytes): 163016677

### Ingest timeline

| time | events/s |
| --- | ---: |
| 2026-11-26T15:01:45Z | 0.00 |
| 2026-11-26T15:02:45Z | 11.82 |
| 2026-11-26T15:03:45Z | 21.82 |
| 2026-11-26T15:04:45Z | 21.82 |
| 2026-11-26T15:05:45Z | 21.82 |
| 2026-11-26T15:06:45Z | 21.82 |
| 2026-11-26T15:07:45Z | 21.82 |
| 2026-11-26T15:08:45Z | 21.82 |
| 2026-11-26T15:09:45Z | 21.82 |
| 2026-11-26T15:10:45Z | 21.82 |
| 2026-11-26T15:11:45Z | 21.82 |


## victorialogs / phase3-victorialogs-spikes

- Preload rows: 1000000
- Window: 2026-11-26T15:12:52Z to 2026-11-26T15:23:05Z
- ingest (events/s): 80.33898305084746
- query avg (ms): 10465.783
- query avg full-text (ms): 10294.498
- query avg exact (ms): 10270.547
- query avg filter (ms): 10160.481
- query avg aggregation (ms): 11155.335
- query p95 (ms): 28987.795
- query p99 (ms): 29797.559
- query p99 full-text (ms): 29799.376
- query p99 exact (ms): 29799.227
- query p99 filter (ms): 29791.455
- query p99 aggregation (ms): 29799.928
- Peak Used Mem (bytes): 1561718784
- CPU Usage (cores): 3.642
- After Preload Disk size (bytes): 158272003
- Disk Storage (bytes): 175953145
- Disk added (bytes): 175944953

### Ingest timeline

| time | events/s |
| --- | ---: |
| 2026-11-26T15:12:52Z | 8.87 |
| 2026-11-26T15:13:52Z | 11.66 |
| 2026-11-26T15:14:52Z | 21.82 |
| 2026-11-26T15:15:52Z | 67.64 |
| 2026-11-26T15:16:52Z | 218.18 |
| 2026-11-26T15:17:52Z | 106.91 |
| 2026-11-26T15:18:52Z | 21.82 |
| 2026-11-26T15:19:52Z | 34.91 |
| 2026-11-26T15:20:52Z | 218.18 |
| 2026-11-26T15:21:52Z | 139.64 |
| 2026-11-26T15:22:52Z | 21.82 |

