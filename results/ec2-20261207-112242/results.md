# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261207-112242

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.8xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Lin Sun's method (fortio, 32 connections, instant mock, 1 KB)

| Host | Gateway | Test | Throughput (req/s) | p50 ms | p90 ms | p99 ms | Success % | Avg CPU % | Peak CPU % | Avg mem MiB | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.2xlarge | direct | max, 3 s | 42716 | 0.38 | 1.95 | 3.98 | 100.00 | - | - | - | - | - |
| c8g.2xlarge | direct | 3000 QPS, 30 s | 2999 | 0.42 | 0.73 | 1.10 | 100.00 | - | - | - | - | - |
| c8g.2xlarge | agentrouter | max, 3 s | 11014 | 2.80 | 3.88 | 6.06 | 100.00 | 340 | 686 | 181 | 196 | config: extproc |
| c8g.2xlarge | agentrouter | 3000 QPS, 30 s | 2999 | 2.67 | 3.31 | 4.34 | 100.00 | 177 | 201 | 210 | 224 | config: extproc |
| c8g.4xlarge | direct | max, 3 s | 44150 | 0.37 | 1.90 | 3.93 | 100.00 | - | - | - | - | - |
| c8g.4xlarge | direct | 3000 QPS, 30 s | 2999 | 0.41 | 0.71 | 1.07 | 100.00 | - | - | - | - | - |
| c8g.4xlarge | agentrouter | max, 3 s | 16933 | 1.84 | 2.44 | 3.47 | 100.00 | 598 | 1203 | 223 | 250 | config: extproc |
| c8g.4xlarge | agentrouter | 3000 QPS, 30 s | 2999 | 1.83 | 2.41 | 2.96 | 100.00 | 197 | 226 | 266 | 301 | config: extproc |

## Overhead (fixed rate, 60 ms mock, 1 KB, non-streaming)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.2xlarge | agentrouter | 5000 | 5000 | 100.00 | 61.66 | 67.85 | +1.22 | +3.26 | 459 | 482 | 393 | 0.023 | config: extproc |
| c8g.2xlarge | agentrouter | 10000 | 10000 | 100.00 | 67.15 | 107.00 | +6.76 | +37.98 | 635 | 656 | 1001 | 0.012 | config: extproc |
| c8g.2xlarge | agentrouter | 20000 | 15085 | 75.42 | 1596.28 | 7015.39 | n/a | n/a | 792 | 838 | 4379 | n/a | config: extproc |
| c8g.4xlarge | agentrouter | 5000 | 5000 | 100.00 | 61.28 | 66.45 | +0.83 | +1.36 | 425 | 441 | 482 | 0.046 | config: extproc |
| c8g.4xlarge | agentrouter | 10000 | 10000 | 100.00 | 61.80 | 84.01 | +1.40 | +14.89 | 756 | 774 | 1007 | 0.023 | config: extproc |
| c8g.4xlarge | agentrouter | 20000 | 20000 | 100.00 | 67.68 | 159.61 | +7.09 | +56.02 | 1192 | 1228 | 2550 | 0.012 | config: extproc |

## Repeatability (headline tests run 3 times)

Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets.

| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |
|---|---|---|---|---|---|---|---|---|
| c8g.2xlarge | direct | lin | max | 3 | 52358 (42716-70688) | 0.33 (0.21-0.38) | 3.60 (2.94-3.98) | 100.00 (100.00-100.00) |
| c8g.2xlarge | direct | lin | 3000 | 3 | 2999 (2999-2999) | 0.42 (0.42-0.42) | 1.09 (1.09-1.10) | 100.00 (100.00-100.00) |
| c8g.2xlarge | agentrouter | lin | max | 3 | 10939 (10863-11014) | 2.82 (2.80-2.83) | 6.08 (5.93-6.26) | 100.00 (100.00-100.00) |
| c8g.2xlarge | agentrouter | lin | 3000 | 3 | 2999 (2999-2999) | 2.66 (2.65-2.67) | 4.11 (3.98-4.34) | 100.00 (100.00-100.00) |
| c8g.2xlarge | direct | overhead | 20000 | 3 | 20000 (20000-20000) | 60.57 (60.54-60.59) | 98.40 (90.92-106.03) | 100.00 (100.00-100.00) |
| c8g.2xlarge | agentrouter | overhead | 20000 | 3 | 15371 (15085-15595) | 1548.62 (1512.20-1596.28) | 7302.47 (7015.39-7554.24) | 76.85 (75.42-77.98) |
| c8g.4xlarge | direct | lin | max | 3 | 53089 (44150-70445) | 0.32 (0.22-0.37) | 3.58 (2.92-3.93) | 100.00 (100.00-100.00) |
| c8g.4xlarge | direct | lin | 3000 | 3 | 2999 (2999-2999) | 0.41 (0.41-0.41) | 1.07 (1.07-1.08) | 100.00 (100.00-100.00) |
| c8g.4xlarge | agentrouter | lin | max | 3 | 16695 (16436-16933) | 1.84 (1.84-1.84) | 3.60 (3.47-3.81) | 100.00 (100.00-100.00) |
| c8g.4xlarge | agentrouter | lin | 3000 | 3 | 2999 (2999-2999) | 1.82 (1.80-1.84) | 2.91 (2.85-2.96) | 100.00 (100.00-100.00) |
| c8g.4xlarge | direct | overhead | 20000 | 3 | 20000 (20000-20000) | 60.58 (60.56-60.59) | 98.55 (94.20-103.59) | 100.00 (100.00-100.00) |
| c8g.4xlarge | agentrouter | overhead | 20000 | 3 | 20000 (20000-20000) | 68.65 (67.68-70.03) | 173.08 (159.61-190.33) | 100.00 (100.00-100.00) |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|
| c8g.2xlarge | arm64 | 0.4152 | agentrouter | 10000 | 0.012 |
| c8g.4xlarge | arm64 | 0.8304 | agentrouter | 20000 | 0.012 |

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c8g.2xlarge | 11 | 8 / 11 | 0 | none |
| c8g.4xlarge | 11 | 7 / 11 | 2 | none |

Mock LLM peak CPU across all runs: 1023% of 3200% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
