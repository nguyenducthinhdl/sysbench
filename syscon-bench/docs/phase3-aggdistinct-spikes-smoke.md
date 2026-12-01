# Phase 3 report

Spikes smoke for approximate distinct-uuid aggregation (BENCH_SECONDS=180, PRELOAD=1M).


## elasticsearch / phase3-elasticsearch-spikes

- Preload rows: 1000000
- Window: 2026-11-26T09:05:18Z to 2026-11-26T09:08:22Z
- ingest (events/s): 47.892612500000006
- query avg (ms): 10.962
- query avg full-text (ms): 2.880
- query avg exact (ms): 2.776
- query avg filter (ms): 4.079
- query avg aggregation (ms): 33.823
- query p95 (ms): 96.833
- query p99 (ms): 220.429
- query p99 full-text (ms): 9.944
- query p99 exact (ms): 9.482
- query p99 filter (ms): 16.787
- query p99 aggregation (ms): 243.296
- Peak Used Mem (bytes): 588544808
- CPU Usage (cores): 1.130
- After Preload Disk size (bytes): 643149927
- Disk Storage (bytes): 300669496
- Disk added (bytes): 300559737

### Ingest timeline

| time | events/s |
| --- | ---: |
| 2026-11-26T09:05:18Z | 0.00 |
| 2026-11-26T09:06:18Z | 114.09 |
| 2026-11-26T09:07:18Z | 70.89 |
| 2026-11-26T09:08:18Z | 70.10 |


## victorialogs / phase3-victorialogs-spikes

- Preload rows: 1000000
- Window: 2026-11-26T09:10:51Z to 2026-11-26T09:14:05Z
- ingest (events/s): 47.59948571428572
- query avg (ms): 10517.224
- query avg full-text (ms): 10298.145
- query avg exact (ms): 10263.328
- query avg filter (ms): 10173.603
- query avg aggregation (ms): 11324.043
- query p95 (ms): 28995.269
- query p99 (ms): 29799.054
- query p99 full-text (ms): 29800.000
- query p99 exact (ms): 29800.000
- query p99 filter (ms): 29796.817
- query p99 aggregation (ms): 29799.467
- Peak Used Mem (bytes): 1613217792
- CPU Usage (cores): 3.614
- After Preload Disk size (bytes): 157678595
- Disk Storage (bytes): 163584813
- Disk added (bytes): 163576621

### Ingest timeline

| time | events/s |
| --- | ---: |
| 2026-11-26T09:10:51Z | 0.00 |
| 2026-11-26T09:11:51Z | 116.73 |
| 2026-11-26T09:12:51Z | 70.91 |
| 2026-11-26T09:13:51Z | 61.57 |

