# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261203-174900

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.4xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Lin Sun's method (fortio, 32 connections, instant mock, 1 KB)

| Host | Gateway | Test | Throughput (req/s) | p50 ms | p90 ms | p99 ms | Success % | Avg CPU % | Peak CPU % | Avg mem MiB | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | direct | max, 3 s | 77436 | 0.27 | 1.01 | 1.84 | 100.00 | - | - | - | - | - |
| c7g.xlarge | direct | 3000 QPS, 30 s | 2999 | 0.29 | 0.58 | 0.91 | 100.00 | - | - | - | - | - |
| c7g.xlarge | agentrouter | max, 3 s | 5180 | 5.92 | 7.94 | 13.47 | 100.00 | 216 | 364 | 157 | 164 | config: tuned |
| c7g.xlarge | agentrouter | 3000 QPS, 30 s | 2999 | 5.08 | 5.92 | 8.87 | 100.00 | 180 | 197 | 180 | 192 | config: tuned |
| c7i.xlarge | direct | max, 3 s | 78637 | 0.27 | 0.99 | 1.76 | 100.00 | - | - | - | - | - |
| c7i.xlarge | direct | 3000 QPS, 30 s | 2999 | 0.29 | 0.57 | 0.89 | 100.00 | - | - | - | - | - |
| c7i.xlarge | agentrouter | max, 3 s | 5252 | 5.83 | 7.78 | 14.51 | 100.00 | 224 | 379 | 142 | 146 | config: tuned |
| c7i.xlarge | agentrouter | 3000 QPS, 30 s | 2999 | 4.56 | 5.57 | 11.72 | 100.00 | 172 | 181 | 143 | 144 | config: tuned |
| c8g.xlarge | direct | max, 3 s | 78275 | 0.27 | 1.00 | 1.81 | 100.00 | - | - | - | - | - |
| c8g.xlarge | direct | 3000 QPS, 30 s | 2999 | 0.29 | 0.59 | 0.97 | 100.00 | - | - | - | - | - |
| c8g.xlarge | agentrouter | max, 3 s | 7165 | 4.32 | 5.83 | 9.60 | 100.00 | 213 | 358 | 159 | 174 | config: tuned |
| c8g.xlarge | agentrouter | 3000 QPS, 30 s | 2999 | 3.87 | 4.71 | 9.05 | 100.00 | 131 | 146 | 180 | 188 | config: tuned |

## Overhead (fixed rate, 60 ms mock, 1 KB, non-streaming)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | agentrouter | 500 | 500 | 100.00 | 61.81 | 62.89 | +1.58 | +1.72 | 91 | 101 | 162 | 0.105 | config: tuned |
| c7g.xlarge | agentrouter | 2000 | 2000 | 100.00 | 62.41 | 68.18 | +1.88 | +7.06 | 261 | 270 | 223 | 0.026 | config: tuned |
| c7g.xlarge | agentrouter | 5000 | 5000 | 100.00 | 71.25 | 90.81 | +10.83 | +29.07 | 367 | 371 | 306 | 0.010 | config: tuned |
| c7i.xlarge | agentrouter | 500 | 500 | 100.00 | 61.73 | 62.86 | +1.51 | +1.69 | 76 | 89 | 146 | 0.129 | config: tuned |
| c7i.xlarge | agentrouter | 2000 | 2000 | 100.00 | 62.15 | 71.14 | +1.59 | +10.03 | 260 | 272 | 179 | 0.032 | config: tuned |
| c7i.xlarge | agentrouter | 5000 | 5000 | 100.00 | 72.27 | 98.31 | +11.84 | +37.11 | 376 | 381 | 272 | 0.013 | config: tuned |
| c8g.xlarge | agentrouter | 500 | 500 | 100.00 | 61.47 | 62.24 | +1.23 | +1.06 | 64 | 71 | 166 | 0.115 | config: tuned |
| c8g.xlarge | agentrouter | 2000 | 2000 | 100.00 | 61.57 | 65.70 | +1.25 | +4.55 | 213 | 218 | 228 | 0.029 | config: tuned |
| c8g.xlarge | agentrouter | 5000 | 5000 | 100.00 | 63.76 | 74.64 | +3.42 | +13.32 | 326 | 333 | 309 | 0.012 | config: tuned |

## Large prompts (64 KB requests, 60 ms mock, 1000 RPS)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | agentrouter | 1000 | 1000 | 100.00 | 62.98 | 71.05 | +2.07 | +9.32 | 218 | 224 | 261 | 0.052 | config: tuned |
| c7i.xlarge | agentrouter | 1000 | 1000 | 100.00 | 62.83 | 73.59 | +1.92 | +11.85 | 204 | 213 | 232 | 0.065 | config: tuned |
| c8g.xlarge | agentrouter | 1000 | 1000 | 100.00 | 62.34 | 68.81 | +1.41 | +7.03 | 166 | 174 | 253 | 0.058 | config: tuned |

## Realistic (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)

The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over.

| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | direct | 200 | 198 | 99.03 | 54 | 63 | 0 | 552.8 | 992.5 | 2735.1 | 4902.7 | 569 | - | - | - | - |
| c7g.xlarge | direct | 500 | 496 | 99.16 | 113 | 140 | 0 | 553.6 | 992.2 | 2743.6 | 4903.0 | 1421 | - | - | - | - |
| c7g.xlarge | direct | 1000 | 990 | 99.01 | 292 | 301 | 0 | 551.8 | 990.7 | 2735.5 | 4895.5 | 2791 | - | - | - | - |
| c7g.xlarge | direct | 2000 | 1980 | 98.99 | 589 | 627 | 0 | 549.7 | 991.6 | 2725.4 | 4898.8 | 5513 | - | - | - | - |
| c7g.xlarge | agentrouter | 200 | 198 | 99.03 | 62 | 54 | 0 | 546.4 | 994.5 | 2703.5 | 4908.1 | 569 | 170 | 181 | 276 | config: tuned |
| c7g.xlarge | agentrouter | 500 | 373 | 74.67 | 113 | 7486 | 0 | 553.9 | 994.1 | 2734.1 | 4901.4 | 1038 | 269 | 277 | 388 | config: tuned |
| c7g.xlarge | agentrouter | 1000 | 373 | 37.28 | 112 | 37522 | 0 | 554.9 | 996.4 | 2733.8 | 4906.5 | 1073 | 299 | 305 | 400 | config: tuned |
| c7g.xlarge | agentrouter | 2000 | 374 | 18.68 | 111 | 97467 | 0 | 555.0 | 998.5 | 2723.1 | 4905.0 | 1160 | 329 | 338 | 446 | config: tuned |
| c7i.xlarge | direct | 200 | 198 | 98.91 | 63 | 68 | 0 | 555.0 | 992.2 | 2751.2 | 4901.5 | 591 | - | - | - | - |
| c7i.xlarge | direct | 500 | 494 | 98.89 | 166 | 167 | 0 | 551.1 | 992.3 | 2732.3 | 4902.9 | 1401 | - | - | - | - |
| c7i.xlarge | direct | 1000 | 990 | 99.05 | 292 | 281 | 0 | 554.2 | 991.7 | 2748.6 | 4900.3 | 2814 | - | - | - | - |
| c7i.xlarge | direct | 2000 | 1980 | 98.99 | 600 | 611 | 0 | 552.0 | 991.5 | 2735.6 | 4897.3 | 5537 | - | - | - | - |
| c7i.xlarge | agentrouter | 200 | 198 | 98.94 | 72 | 55 | 0 | 550.7 | 992.3 | 2724.1 | 4896.8 | 577 | 137 | 147 | 279 | config: tuned |
| c7i.xlarge | agentrouter | 500 | 373 | 74.64 | 109 | 7499 | 0 | 553.4 | 994.1 | 2733.9 | 4903.0 | 1041 | 241 | 254 | 385 | config: tuned |
| c7i.xlarge | agentrouter | 1000 | 374 | 37.39 | 110 | 37454 | 0 | 552.5 | 994.1 | 2725.7 | 4898.2 | 1062 | 282 | 290 | 383 | config: tuned |
| c7i.xlarge | agentrouter | 2000 | 374 | 18.70 | 124 | 97439 | 0 | 557.8 | 997.0 | 2739.8 | 4903.3 | 1088 | 330 | 341 | 361 | config: tuned |
| c8g.xlarge | direct | 200 | 198 | 99.07 | 62 | 50 | 0 | 557.3 | 992.5 | 2755.9 | 4907.6 | 588 | - | - | - | - |
| c8g.xlarge | direct | 500 | 495 | 98.99 | 150 | 154 | 0 | 555.2 | 991.6 | 2753.4 | 4900.1 | 1429 | - | - | - | - |
| c8g.xlarge | direct | 1000 | 990 | 98.98 | 300 | 309 | 0 | 551.9 | 992.2 | 2735.3 | 4902.1 | 2782 | - | - | - | - |
| c8g.xlarge | direct | 2000 | 1980 | 99.00 | 629 | 570 | 0 | 551.0 | 991.4 | 2731.1 | 4897.4 | 5519 | - | - | - | - |
| c8g.xlarge | agentrouter | 200 | 198 | 98.88 | 73 | 62 | 0 | 557.3 | 993.6 | 2760.6 | 4906.5 | 575 | 125 | 134 | 276 | config: tuned |
| c8g.xlarge | agentrouter | 500 | 373 | 74.63 | 124 | 7488 | 0 | 551.5 | 993.8 | 2729.2 | 4904.5 | 1045 | 208 | 217 | 378 | config: tuned |
| c8g.xlarge | agentrouter | 1000 | 375 | 37.48 | 131 | 37383 | 0 | 552.4 | 993.1 | 2730.4 | 4899.3 | 1071 | 247 | 253 | 443 | config: tuned |
| c8g.xlarge | agentrouter | 2000 | 372 | 18.62 | 141 | 97519 | 0 | 558.9 | 994.5 | 2758.9 | 4901.5 | 1136 | 276 | 282 | 401 | config: tuned |

## Repeatability (headline tests run 3 times)

Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets.

| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |
|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | direct | lin | max | 3 | 76760 (76284-77436) | 0.27 (0.27-0.28) | 1.88 (1.84-1.90) | 100.00 (100.00-100.00) |
| c7g.xlarge | direct | lin | 3000 | 3 | 2999 (2999-2999) | 0.29 (0.29-0.29) | 0.91 (0.91-0.92) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentrouter | lin | max | 3 | 5092 (5041-5180) | 6.04 (5.92-6.12) | 13.19 (12.94-13.47) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentrouter | lin | 3000 | 3 | 2999 (2999-2999) | 5.09 (5.05-5.15) | 10.13 (8.87-10.84) | 100.00 (100.00-100.00) |
| c7g.xlarge | direct | overhead | 5000 | 3 | 5000 (5000-5000) | 60.42 (60.41-60.42) | 61.46 (61.24-61.74) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentrouter | overhead | 5000 | 3 | 5000 (5000-5000) | 72.23 (71.25-73.56) | 101.58 (90.81-114.30) | 100.00 (100.00-100.00) |
| c7g.xlarge | direct | realistic | 2000 | 3 | 1980 (1980-1980) | 2729.33 (2723.36-2739.22) | 4898.29 (4897.57-4898.78) | 98.98 (98.97-98.99) |
| c7g.xlarge | agentrouter | realistic | 2000 | 3 | 374 (373-375) | 2726.72 (2710.09-2746.98) | 4903.94 (4903.31-4904.98) | 18.69 (18.67-18.73) |
| c7i.xlarge | direct | lin | max | 3 | 78289 (77907-78637) | 0.27 (0.27-0.27) | 1.80 (1.76-1.82) | 100.00 (100.00-100.00) |
| c7i.xlarge | direct | lin | 3000 | 3 | 2999 (2999-2999) | 0.30 (0.29-0.30) | 0.90 (0.89-0.90) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentrouter | lin | max | 3 | 5279 (5252-5329) | 5.77 (5.68-5.83) | 14.94 (14.51-15.35) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentrouter | lin | 3000 | 3 | 2999 (2999-2999) | 4.57 (4.56-4.57) | 11.59 (11.41-11.72) | 100.00 (100.00-100.00) |
| c7i.xlarge | direct | overhead | 5000 | 3 | 5000 (5000-5000) | 60.42 (60.40-60.44) | 61.24 (61.20-61.27) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentrouter | overhead | 5000 | 3 | 5000 (5000-5000) | 72.40 (72.27-72.58) | 97.99 (97.18-98.46) | 100.00 (100.00-100.00) |
| c7i.xlarge | direct | realistic | 2000 | 3 | 1980 (1980-1981) | 2731.83 (2728.25-2735.64) | 4899.27 (4897.32-4900.84) | 99.01 (98.99-99.04) |
| c7i.xlarge | agentrouter | realistic | 2000 | 3 | 374 (373-375) | 2729.03 (2718.31-2739.84) | 4902.40 (4899.62-4904.25) | 18.69 (18.64-18.74) |
| c8g.xlarge | direct | lin | max | 3 | 77230 (75890-78275) | 0.27 (0.27-0.28) | 1.83 (1.81-1.88) | 100.00 (100.00-100.00) |
| c8g.xlarge | direct | lin | 3000 | 3 | 2999 (2999-2999) | 0.29 (0.28-0.29) | 0.97 (0.96-0.97) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentrouter | lin | max | 3 | 7098 (6957-7171) | 4.32 (4.25-4.38) | 10.36 (9.60-10.74) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentrouter | lin | 3000 | 3 | 2999 (2999-2999) | 3.70 (3.58-3.87) | 8.00 (7.24-9.05) | 100.00 (100.00-100.00) |
| c8g.xlarge | direct | overhead | 5000 | 3 | 5000 (5000-5000) | 60.33 (60.31-60.34) | 61.33 (61.28-61.38) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentrouter | overhead | 5000 | 3 | 5000 (5000-5000) | 63.90 (63.76-64.00) | 75.23 (74.64-76.23) | 100.00 (100.00-100.00) |
| c8g.xlarge | direct | realistic | 2000 | 3 | 1980 (1980-1980) | 2730.19 (2725.67-2733.83) | 4897.58 (4896.27-4899.07) | 98.99 (98.99-99.00) |
| c8g.xlarge | agentrouter | realistic | 2000 | 3 | 373 (372-374) | 2742.02 (2718.83-2758.86) | 4899.73 (4896.52-4901.49) | 18.65 (18.62-18.71) |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|
| c7g.xlarge | arm64 | 0.1887 | agentrouter | 5000 | 0.010 |
| c7i.xlarge | x86_64 | 0.2331 | agentrouter | 5000 | 0.013 |
| c8g.xlarge | arm64 | 0.2076 | agentrouter | 5000 | 0.012 |

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c7g.xlarge | 18 | 5 / 71 | 0 | none |
| c7i.xlarge | 18 | 3 / 20 | 0 | none |
| c8g.xlarge | 18 | 4 / 29 | 1 | none |

Mock LLM peak CPU across all runs: 758% of 1600% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
