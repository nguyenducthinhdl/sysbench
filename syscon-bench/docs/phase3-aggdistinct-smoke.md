# Phase 3 report

Each section is one official hour. The table is the ingest rate across that hour.

**Aggregation:** approximate distinct uuid — CH `uniq`, ES `cardinality` (HLL), VL `count_uniq`. (CH re-run replaces prior `uniqExact`.)

## elasticsearch / phase3-elasticsearch-steady

- Preload rows: 1000000
- Window: 2026-11-26T08:09:50Z to 2026-11-26T08:12:53Z
- ingest (events/s): 11.304767676767677
- query avg (ms): 11.076
- query avg full-text (ms): 2.666
- query avg exact (ms): 2.748
- query avg filter (ms): 3.527
- query avg aggregation (ms): 34.839
- query p95 (ms): 96.250
- query p99 (ms): 219.444
- query p99 full-text (ms): 8.564
- query p99 exact (ms): 8.921
- query p99 filter (ms): 9.671
- query p99 aggregation (ms): 242.231
- Peak Used Mem (bytes): 665348416
- CPU Usage (cores): 0.889
- After Preload Disk size (bytes): 612117067
- Disk Storage (bytes): 291821408
- Disk added (bytes): 291680496

### Ingest timeline

| time | events/s |
| --- | ---: |
| 2026-11-26T08:09:50Z | 0.00 |
| 2026-11-26T08:10:50Z | 21.82 |
| 2026-11-26T08:11:50Z | 21.82 |
| 2026-11-26T08:12:50Z | 17.03 |

## victorialogs / phase3-victorialogs-steady

- Preload rows: 1000000
- Window: 2026-11-26T08:13:57Z to 2026-11-26T08:17:11Z
- ingest (events/s): 14.50093651948052
- query avg (ms): 10410.458
- query avg full-text (ms): 10246.849
- query avg exact (ms): 10182.961
- query avg filter (ms): 10071.000
- query avg aggregation (ms): 11131.442
- query p95 (ms): 28974.511
- query p99 (ms): 29794.902
- query p99 full-text (ms): 29796.213
- query p99 exact (ms): 29796.528
- query p99 filter (ms): 29787.469
- query p99 aggregation (ms): 29798.847
- Peak Used Mem (bytes): 1477324800
- CPU Usage (cores): 3.769
- After Preload Disk size (bytes): 154538157
- Disk Storage (bytes): 156228129
- Disk added (bytes): 156219937

### Ingest timeline

| time | events/s |
| --- | ---: |
| 2026-11-26T08:13:57Z | 0.00 |
| 2026-11-26T08:14:57Z | 21.82 |
| 2026-11-26T08:15:57Z | 21.82 |
| 2026-11-26T08:16:57Z | 17.26 |

## clickhouse / phase3-clickhouse-steady

- Preload rows: 1000000
- Window: 2026-11-26T08:21:25Z to 2026-11-26T08:24:28Z
- ingest (events/s): 10.390375
- query avg (ms): 16.625
- query avg full-text (ms): 7.625
- query avg exact (ms): 11.242
- query avg filter (ms): 6.291
- query avg aggregation (ms): 42.280
- query p95 (ms): 48.041
- query p99 (ms): 87.097
- query p99 full-text (ms): 23.007
- query p99 exact (ms): 40.092
- query p99 filter (ms): 16.162
- query p99 aggregation (ms): 99.293
- Peak Used Mem (bytes): 1070292992
- CPU Usage (cores): 0.933
- After Preload Disk size (bytes): 717118059
- Disk Storage (bytes): 819274331
- Disk added (bytes): 816119367

### Ingest timeline

| time | events/s |
| --- | ---: |
| 2026-11-26T08:21:25Z | 0.00 |
| 2026-11-26T08:22:25Z | 21.82 |
| 2026-11-26T08:23:25Z | 21.82 |
| 2026-11-26T08:24:25Z | 12.47 |

