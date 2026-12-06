# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261207-002934

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.4xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Lin Sun's method (fortio, 32 connections, instant mock, 1 KB)

| Host | Gateway | Test | Throughput (req/s) | p50 ms | p90 ms | p99 ms | Success % | Avg CPU % | Peak CPU % | Avg mem MiB | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | direct | max, 3 s | 77049 | 0.27 | 1.03 | 1.85 | 100.00 | - | - | - | - | - |
| c7g.xlarge | direct | 3000 QPS, 30 s | 2999 | 0.29 | 0.59 | 0.96 | 100.00 | - | - | - | - | - |
| c7g.xlarge | agentgateway | max, 3 s | 18892 | 1.67 | 2.33 | 2.89 | 100.00 | 221 | 384 | 20 | 22 | - |
| c7g.xlarge | agentgateway | 3000 QPS, 30 s | 2999 | 1.50 | 1.80 | 2.18 | 100.00 | 60 | 67 | 19 | 20 | - |
| c7g.xlarge | bifrost | max, 3 s | 7222 | 3.80 | 7.63 | 14.79 | 100.00 | 190 | 404 | 643 | 747 | - |
| c7g.xlarge | bifrost | 3000 QPS, 30 s | 2999 | 3.02 | 4.25 | 7.83 | 100.00 | 157 | 176 | 604 | 671 | - |
| c7g.xlarge | agentrouter | max, 3 s | 5307 | 5.82 | 7.59 | 12.86 | 100.00 | 181 | 364 | 169 | 180 | config: extproc |
| c7g.xlarge | agentrouter | 3000 QPS, 30 s | 2999 | 4.94 | 5.93 | 10.20 | 100.00 | 169 | 190 | 180 | 199 | config: extproc |
| c7g.xlarge | litellm | max, 3 s | 263 | 31.41 | 367.07 | 415.40 | 100.00 | 212 | 393 | 5256 | 5259 | - |
| c7g.xlarge | litellm | 3000 QPS, 30 s | 269 | 104.36 | 238.87 | 255.49 | 100.00 | 345 | 393 | 5264 | 5264 | - |
| c7i.xlarge | direct | max, 3 s | 77899 | 0.26 | 1.02 | 1.81 | 100.00 | - | - | - | - | - |
| c7i.xlarge | direct | 3000 QPS, 30 s | 2999 | 0.30 | 0.58 | 0.91 | 100.00 | - | - | - | - | - |
| c7i.xlarge | agentrouter | max, 3 s | 5336 | 5.71 | 7.40 | 14.36 | 100.00 | 227 | 383 | 150 | 153 | config: extproc |
| c7i.xlarge | agentrouter | 3000 QPS, 30 s | 2999 | 4.49 | 5.51 | 11.91 | 100.00 | 163 | 188 | 157 | 164 | config: extproc |
| c7i.xlarge | litellm | max, 3 s | 237 | 104.00 | 279.76 | 299.32 | 100.00 | 256 | 391 | 5185 | 5186 | - |
| c7i.xlarge | litellm | 3000 QPS, 30 s | 238 | 163.64 | 272.72 | 289.15 | 100.00 | 355 | 400 | 5187 | 5188 | - |
| c7i.xlarge | agentgateway | max, 3 s | 24004 | 1.32 | 1.77 | 2.34 | 100.00 | 181 | 368 | 18 | 20 | - |
| c7i.xlarge | agentgateway | 3000 QPS, 30 s | 2999 | 1.32 | 1.57 | 1.77 | 100.00 | 43 | 48 | 18 | 19 | - |
| c7i.xlarge | bifrost | max, 3 s | 6882 | 3.91 | 8.32 | 16.66 | 100.00 | 193 | 401 | 599 | 667 | - |
| c7i.xlarge | bifrost | 3000 QPS, 30 s | 2999 | 2.92 | 3.99 | 7.87 | 100.00 | 153 | 175 | 580 | 617 | - |
| c8g.xlarge | direct | max, 3 s | 77706 | 0.27 | 1.00 | 1.81 | 100.00 | - | - | - | - | - |
| c8g.xlarge | direct | 3000 QPS, 30 s | 2999 | 0.32 | 0.58 | 0.90 | 100.00 | - | - | - | - | - |
| c8g.xlarge | bifrost | max, 3 s | 10764 | 2.55 | 5.11 | 10.06 | 100.00 | 233 | 400 | 688 | 777 | - |
| c8g.xlarge | bifrost | 3000 QPS, 30 s | 2999 | 2.05 | 2.90 | 5.89 | 100.00 | 108 | 128 | 579 | 651 | - |
| c8g.xlarge | agentrouter | max, 3 s | 7264 | 4.22 | 5.78 | 10.37 | 100.00 | 214 | 361 | 163 | 174 | config: extproc |
| c8g.xlarge | agentrouter | 3000 QPS, 30 s | 2999 | 3.95 | 4.93 | 8.47 | 100.00 | 128 | 145 | 180 | 190 | config: extproc |
| c8g.xlarge | litellm | max, 3 s | 333 | 104.03 | 181.25 | 198.63 | 100.00 | 203 | 378 | 5247 | 5253 | - |
| c8g.xlarge | litellm | 3000 QPS, 30 s | 326 | 102.18 | 181.39 | 199.21 | 100.00 | 345 | 398 | 5260 | 5260 | - |
| c8g.xlarge | agentgateway | max, 3 s | 30513 | 1.04 | 1.37 | 1.74 | 100.00 | 218 | 368 | 22 | 23 | - |
| c8g.xlarge | agentgateway | 3000 QPS, 30 s | 2999 | 0.91 | 1.13 | 1.37 | 100.00 | 34 | 39 | 19 | 20 | - |

## Overhead (fixed rate, 60 ms mock, 1 KB, non-streaming)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | agentgateway | 500 | 500 | 100.00 | 60.75 | 61.59 | +0.52 | +0.41 | 16 | 18 | 24 | 0.105 | - |
| c7g.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.96 | 61.59 | +0.54 | +0.45 | 62 | 65 | 60 | 0.026 | - |
| c7g.xlarge | agentgateway | 5000 | 5000 | 100.00 | 60.81 | 62.78 | +0.47 | +1.55 | 144 | 149 | 155 | 0.010 | - |
| c7g.xlarge | bifrost | 500 | 500 | 100.00 | 61.02 | 61.85 | +0.78 | +0.67 | 38 | 46 | 546 | 0.105 | - |
| c7g.xlarge | bifrost | 2000 | 2000 | 100.00 | 60.97 | 62.74 | +0.56 | +1.60 | 142 | 156 | 740 | 0.026 | - |
| c7g.xlarge | bifrost | 5000 | 5000 | 100.00 | 61.47 | 120.73 | +1.12 | +59.50 | 310 | 327 | 1741 | 0.010 | - |
| c7g.xlarge | agentrouter | 500 | 500 | 100.00 | 61.67 | 62.75 | +1.44 | +1.57 | 85 | 94 | 182 | 0.105 | config: extproc |
| c7g.xlarge | agentrouter | 2000 | 2000 | 100.00 | 62.33 | 68.64 | +1.91 | +7.50 | 265 | 273 | 254 | 0.026 | config: extproc |
| c7g.xlarge | agentrouter | 5000 | 5000 | 100.00 | 72.10 | 96.37 | +11.75 | +35.14 | 365 | 371 | 547 | 0.010 | config: extproc |
| c7g.xlarge | litellm | 500 | 425 | 85.09 | 22638.63 | 54905.87 | n/a | n/a | 377 | 397 | 5369 | n/a | - |
| c7g.xlarge | litellm | 2000 | 167 | 8.35 | 42787.55 | 59734.71 | n/a | n/a | 376 | 392 | 5373 | n/a | - |
| c7g.xlarge | litellm | 5000 | 257 | 5.15 | 58575.39 | 59938.84 | n/a | n/a | 376 | 394 | 5368 | n/a | - |
| c7i.xlarge | agentrouter | 500 | 500 | 100.00 | 61.54 | 62.60 | +1.30 | +1.43 | 75 | 86 | 161 | 0.129 | config: extproc |
| c7i.xlarge | agentrouter | 2000 | 2000 | 100.00 | 61.96 | 70.87 | +1.43 | +9.75 | 254 | 263 | 210 | 0.032 | config: extproc |
| c7i.xlarge | agentrouter | 5000 | 5000 | 100.00 | 69.16 | 91.11 | +8.79 | +29.92 | 375 | 380 | 344 | 0.013 | config: extproc |
| c7i.xlarge | litellm | 500 | 365 | 73.01 | 32153.94 | 56058.31 | n/a | n/a | 388 | 410 | 5288 | n/a | - |
| c7i.xlarge | litellm | 2000 | 151 | 7.55 | 45790.53 | 59681.74 | n/a | n/a | 388 | 411 | 5290 | n/a | - |
| c7i.xlarge | litellm | 5000 | 164 | 3.28 | 31397.05 | 59561.75 | n/a | n/a | 389 | 407 | 5288 | n/a | - |
| c7i.xlarge | agentgateway | 500 | 500 | 100.00 | 60.95 | 61.93 | +0.72 | +0.76 | 14 | 15 | 26 | 0.129 | - |
| c7i.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.82 | 61.55 | +0.29 | +0.43 | 45 | 48 | 44 | 0.032 | - |
| c7i.xlarge | agentgateway | 5000 | 5000 | 100.00 | 60.90 | 62.65 | +0.53 | +1.46 | 103 | 108 | 151 | 0.013 | - |
| c7i.xlarge | bifrost | 500 | 500 | 100.00 | 61.11 | 62.07 | +0.87 | +0.90 | 37 | 48 | 576 | 0.129 | - |
| c7i.xlarge | bifrost | 2000 | 2000 | 100.00 | 60.96 | 62.12 | +0.43 | +1.00 | 133 | 148 | 705 | 0.032 | - |
| c7i.xlarge | bifrost | 5000 | 5000 | 100.00 | 61.31 | 144.33 | +0.94 | +83.14 | 308 | 327 | 1655 | 0.013 | - |
| c8g.xlarge | bifrost | 500 | 500 | 100.00 | 60.85 | 61.69 | +0.63 | +0.53 | 28 | 34 | 538 | 0.115 | - |
| c8g.xlarge | bifrost | 2000 | 2000 | 100.00 | 60.97 | 61.83 | +0.45 | +0.77 | 102 | 112 | 722 | 0.029 | - |
| c8g.xlarge | bifrost | 5000 | 5000 | 100.00 | 60.94 | 80.74 | +0.56 | +19.56 | 231 | 249 | 1482 | 0.012 | - |
| c8g.xlarge | agentrouter | 500 | 500 | 100.00 | 61.47 | 62.20 | +1.24 | +1.04 | 64 | 71 | 171 | 0.115 | config: extproc |
| c8g.xlarge | agentrouter | 2000 | 2000 | 100.00 | 61.55 | 66.22 | +1.04 | +5.16 | 210 | 214 | 255 | 0.029 | config: extproc |
| c8g.xlarge | agentrouter | 5000 | 5000 | 100.00 | 63.97 | 75.79 | +3.59 | +14.60 | 329 | 333 | 395 | 0.012 | config: extproc |
| c8g.xlarge | litellm | 500 | 443 | 88.52 | 9998.01 | 48131.41 | n/a | n/a | 375 | 394 | 5366 | n/a | - |
| c8g.xlarge | litellm | 2000 | 292 | 14.61 | 47537.94 | 59583.15 | n/a | n/a | 375 | 402 | 5382 | n/a | - |
| c8g.xlarge | litellm | 5000 | 284 | 5.68 | 46145.47 | 59474.24 | n/a | n/a | 374 | 400 | 5380 | n/a | - |
| c8g.xlarge | agentgateway | 500 | 500 | 100.00 | 60.63 | 61.45 | +0.40 | +0.29 | 10 | 10 | 29 | 0.115 | - |
| c8g.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.79 | 61.50 | +0.28 | +0.45 | 38 | 39 | 56 | 0.029 | - |
| c8g.xlarge | agentgateway | 5000 | 5000 | 100.00 | 60.83 | 62.38 | +0.45 | +1.19 | 88 | 90 | 153 | 0.012 | - |

## Large prompts (64 KB requests, 60 ms mock, 1000 RPS)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | agentgateway | 1000 | 1000 | 100.00 | 61.37 | 62.41 | +0.45 | +0.65 | 47 | 50 | 74 | 0.052 | - |
| c7g.xlarge | bifrost | 1000 | 1000 | 100.00 | 62.17 | 64.14 | +1.25 | +2.39 | 175 | 184 | 740 | 0.052 | - |
| c7g.xlarge | agentrouter | 1000 | 1000 | 100.00 | 62.86 | 71.41 | +1.94 | +9.66 | 210 | 216 | 258 | 0.052 | config: extproc |
| c7g.xlarge | litellm | 1000 | 307 | 30.74 | 44535.43 | 59903.71 | n/a | n/a | 376 | 400 | 5365 | n/a | - |
| c7i.xlarge | agentrouter | 1000 | 1000 | 100.00 | 62.63 | 72.78 | +1.72 | +11.04 | 203 | 216 | 275 | 0.065 | config: extproc |
| c7i.xlarge | litellm | 1000 | 189 | 18.86 | 45364.05 | 59560.64 | n/a | n/a | 386 | 410 | 5332 | n/a | - |
| c7i.xlarge | agentgateway | 1000 | 1000 | 100.00 | 61.35 | 62.38 | +0.44 | +0.64 | 38 | 40 | 71 | 0.065 | - |
| c7i.xlarge | bifrost | 1000 | 1000 | 100.00 | 61.90 | 64.31 | +1.00 | +2.57 | 160 | 171 | 701 | 0.065 | - |
| c8g.xlarge | bifrost | 1000 | 1000 | 100.00 | 61.95 | 63.67 | +1.05 | +1.94 | 144 | 147 | 690 | 0.058 | - |
| c8g.xlarge | agentrouter | 1000 | 1000 | 100.00 | 62.32 | 69.14 | +1.42 | +7.40 | 169 | 179 | 250 | 0.058 | config: extproc |
| c8g.xlarge | litellm | 1000 | 505 | 50.55 | 44353.93 | 59900.08 | n/a | n/a | 376 | 398 | 5394 | n/a | - |
| c8g.xlarge | agentgateway | 1000 | 1000 | 100.00 | 61.33 | 62.30 | +0.43 | +0.57 | 32 | 33 | 74 | 0.058 | - |

## Anthropic Messages API (/v1/messages, 60 ms mock, 1 KB, fixed rate)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.92 | 61.54 | +0.52 | +0.40 | 58 | 60 | 58 | 0.026 | - |
| c7g.xlarge | bifrost | 2000 | 2000 | 100.00 | 60.99 | 63.22 | +0.59 | +2.07 | 144 | 149 | 762 | 0.026 | - |
| c7g.xlarge | litellm | 2000 | 193 | 9.63 | 51011.28 | 59526.77 | n/a | n/a | 394 | 410 | 5424 | n/a | - |
| c7i.xlarge | litellm | 2000 | 128 | 6.40 | 39825.74 | 59679.65 | n/a | n/a | 394 | 409 | 5347 | n/a | - |
| c7i.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.80 | 61.53 | +0.31 | +0.40 | 42 | 45 | 53 | 0.032 | - |
| c7i.xlarge | bifrost | 2000 | 2000 | 100.00 | 60.97 | 62.17 | +0.48 | +1.04 | 141 | 145 | 749 | 0.032 | - |
| c8g.xlarge | bifrost | 2000 | 2000 | 100.00 | 60.95 | 62.08 | +0.42 | +0.99 | 104 | 106 | 741 | 0.029 | - |
| c8g.xlarge | litellm | 2000 | 352 | 17.61 | 47657.21 | 59671.02 | n/a | n/a | 393 | 408 | 5461 | n/a | - |
| c8g.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.78 | 61.49 | +0.25 | +0.40 | 37 | 37 | 56 | 0.029 | - |

## Realistic (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)

The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over.

| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | direct | 200 | 198 | 99.12 | 52 | 53 | 0 | 547.0 | 991.9 | 2721.3 | 4903.0 | 579 | - | - | - | - |
| c7g.xlarge | direct | 500 | 495 | 98.98 | 148 | 157 | 0 | 553.4 | 991.3 | 2742.9 | 4897.9 | 1412 | - | - | - | - |
| c7g.xlarge | direct | 1000 | 990 | 99.00 | 281 | 320 | 0 | 550.1 | 991.6 | 2727.7 | 4900.4 | 2773 | - | - | - | - |
| c7g.xlarge | direct | 2000 | 1980 | 98.99 | 607 | 600 | 0 | 551.3 | 991.8 | 2732.9 | 4899.2 | 5550 | - | - | - | - |
| c7g.xlarge | agentgateway | 200 | 198 | 99.03 | 50 | 67 | 0 | 549.4 | 990.8 | 2723.5 | 4898.4 | 578 | 38 | 41 | 89 | - |
| c7g.xlarge | agentgateway | 500 | 494 | 98.90 | 176 | 155 | 0 | 550.1 | 991.6 | 2722.0 | 4897.6 | 1411 | 91 | 96 | 195 | - |
| c7g.xlarge | agentgateway | 1000 | 990 | 99.01 | 311 | 281 | 0 | 550.5 | 991.8 | 2719.7 | 4899.3 | 2767 | 176 | 183 | 360 | - |
| c7g.xlarge | agentgateway | 2000 | 1980 | 98.99 | 560 | 650 | 0 | 552.8 | 993.4 | 2727.2 | 4894.4 | 5567 | 353 | 363 | 666 | - |
| c7g.xlarge | bifrost | 200 | 198 | 98.93 | 81 | 47 | 0 | 560.1 | 992.8 | 2775.2 | 4904.1 | 582 | 102 | 115 | 747 | - |
| c7g.xlarge | bifrost | 500 | 495 | 99.08 | 141 | 134 | 0 | 553.0 | 996.7 | 2717.1 | 4905.2 | 1401 | 236 | 254 | 1249 | - |
| c7g.xlarge | bifrost | 1000 | 990 | 98.98 | 323 | 286 | 0 | 722.3 | 1355.6 | 2866.6 | 5066.7 | 2989 | 393 | 407 | 2066 | - |
| c7g.xlarge | bifrost | 2000 | 245 | 12.25 | 80 | 101 | 105114 | 14351.7 | 29754.2 | 19992.7 | 31483.5 | 30000 | 394 | 414 | 6082 | crashed: out of memory |
| c7g.xlarge | agentrouter | 200 | 198 | 99.04 | 54 | 61 | 0 | 557.4 | 994.3 | 2759.1 | 4909.5 | 574 | 164 | 174 | 318 | config: extproc |
| c7g.xlarge | agentrouter | 500 | 495 | 98.94 | 146 | 171 | 0 | 555.9 | 995.8 | 2740.4 | 4905.2 | 1434 | 298 | 306 | 501 | config: extproc |
| c7g.xlarge | agentrouter | 1000 | 990 | 99.00 | 310 | 292 | 0 | 852.0 | 1699.0 | 3015.0 | 5367.4 | 3173 | 396 | 409 | 1108 | config: extproc |
| c7g.xlarge | agentrouter | 2000 | 1768 | 88.40 | 576 | 5710 | 7630 | 3686.8 | 56573.8 | 5771.9 | 58645.8 | 30000 | 395 | 407 | 2954 | config: extproc |
| c7g.xlarge | litellm | 200 | 69 | 34.29 | 25 | 13 | 7847 | 26055.5 | 57589.0 | 50111.3 | 59889.4 | 10324 | 360 | 374 | 6142 | crashed: out of memory |
| c7g.xlarge | litellm | 500 | 50 | 9.96 | 10 | 10 | 26991 | 45447.1 | 58176.7 | 53447.9 | 59839.1 | 28112 | 363 | 377 | 6103 | - |
| c7g.xlarge | litellm | 1000 | 64 | 6.41 | 22 | 24 | 56109 | 43076.6 | 58176.2 | 49745.3 | 59713.7 | 30000 | 363 | 378 | 6089 | - |
| c7g.xlarge | litellm | 2000 | 76 | 3.77 | 22 | 12 | 115436 | 42432.6 | 57911.8 | 51858.1 | 59780.7 | 30000 | 363 | 378 | 6083 | - |
| c7i.xlarge | direct | 200 | 198 | 99.08 | 55 | 56 | 0 | 542.0 | 990.4 | 2691.7 | 4893.1 | 569 | - | - | - | - |
| c7i.xlarge | direct | 500 | 495 | 98.99 | 154 | 149 | 0 | 553.1 | 992.1 | 2740.8 | 4902.4 | 1403 | - | - | - | - |
| c7i.xlarge | direct | 1000 | 990 | 98.99 | 309 | 299 | 0 | 548.6 | 991.3 | 2719.8 | 4898.0 | 2829 | - | - | - | - |
| c7i.xlarge | direct | 2000 | 1980 | 99.02 | 580 | 597 | 0 | 551.1 | 991.8 | 2731.3 | 4898.8 | 5540 | - | - | - | - |
| c7i.xlarge | agentrouter | 200 | 198 | 98.88 | 62 | 73 | 0 | 549.9 | 992.0 | 2724.1 | 4897.6 | 585 | 120 | 132 | 265 | config: extproc |
| c7i.xlarge | agentrouter | 500 | 495 | 98.93 | 157 | 165 | 0 | 554.9 | 993.7 | 2740.4 | 4901.1 | 1403 | 251 | 267 | 440 | config: extproc |
| c7i.xlarge | agentrouter | 1000 | 990 | 99.01 | 306 | 286 | 0 | 608.7 | 1092.3 | 2781.1 | 4949.1 | 2893 | 392 | 400 | 742 | config: extproc |
| c7i.xlarge | agentrouter | 2000 | 1858 | 92.91 | 551 | 6402 | 1551 | 3868.1 | 56605.3 | 5940.5 | 58412.8 | 27412 | 396 | 404 | 2707 | config: extproc |
| c7i.xlarge | litellm | 200 | 63 | 31.63 | 19 | 19 | 8166 | 27331.5 | 57715.6 | 50040.9 | 59905.6 | 10562 | 377 | 391 | 5994 | - |
| c7i.xlarge | litellm | 500 | 45 | 9.00 | 13 | 12 | 27274 | 44947.5 | 58232.7 | 52630.8 | 59879.5 | 27829 | 377 | 389 | 5944 | - |
| c7i.xlarge | litellm | 1000 | 59 | 5.91 | 19 | 23 | 56411 | 43151.7 | 57743.8 | 48576.4 | 59639.8 | 30000 | 379 | 393 | 5929 | - |
| c7i.xlarge | litellm | 2000 | 62 | 3.11 | 19 | 20 | 116228 | 42935.6 | 57588.9 | 51961.7 | 59903.2 | 30000 | 378 | 396 | 5922 | - |
| c7i.xlarge | agentgateway | 200 | 198 | 99.03 | 66 | 50 | 0 | 554.8 | 990.6 | 2756.0 | 4895.1 | 580 | 26 | 30 | 98 | - |
| c7i.xlarge | agentgateway | 500 | 495 | 98.98 | 145 | 161 | 0 | 552.2 | 992.6 | 2736.9 | 4903.1 | 1403 | 63 | 68 | 194 | - |
| c7i.xlarge | agentgateway | 1000 | 990 | 98.99 | 306 | 302 | 0 | 550.0 | 992.0 | 2717.2 | 4900.0 | 2769 | 128 | 146 | 363 | - |
| c7i.xlarge | agentgateway | 2000 | 1980 | 99.02 | 562 | 616 | 0 | 549.8 | 992.3 | 2713.5 | 4890.0 | 5526 | 265 | 295 | 699 | - |
| c7i.xlarge | bifrost | 200 | 198 | 99.01 | 60 | 59 | 0 | 556.0 | 993.5 | 2755.0 | 4907.7 | 575 | 85 | 101 | 734 | - |
| c7i.xlarge | bifrost | 500 | 495 | 99.05 | 145 | 141 | 0 | 556.3 | 997.1 | 2731.1 | 4909.9 | 1416 | 206 | 237 | 1199 | - |
| c7i.xlarge | bifrost | 1000 | 989 | 98.92 | 331 | 318 | 0 | 709.8 | 1386.4 | 2857.8 | 5076.2 | 3030 | 381 | 398 | 2063 | - |
| c7i.xlarge | bifrost | 2000 | 445 | 22.25 | 132 | 145 | 93029 | 10107.4 | 40571.6 | 12893.9 | 41900.9 | 30000 | 392 | 414 | 6135 | crashed: out of memory |
| c8g.xlarge | direct | 200 | 198 | 99.12 | 49 | 56 | 0 | 547.1 | 990.1 | 2712.7 | 4891.5 | 577 | - | - | - | - |
| c8g.xlarge | direct | 500 | 495 | 98.97 | 152 | 157 | 0 | 552.3 | 992.2 | 2737.4 | 4902.1 | 1410 | - | - | - | - |
| c8g.xlarge | direct | 1000 | 990 | 99.02 | 284 | 302 | 0 | 551.7 | 992.0 | 2735.6 | 4900.9 | 2796 | - | - | - | - |
| c8g.xlarge | direct | 2000 | 1981 | 99.03 | 588 | 570 | 0 | 549.1 | 991.9 | 2721.4 | 4899.2 | 5524 | - | - | - | - |
| c8g.xlarge | bifrost | 200 | 198 | 98.88 | 60 | 74 | 0 | 554.0 | 992.4 | 2747.0 | 4902.4 | 581 | 79 | 91 | 757 | - |
| c8g.xlarge | bifrost | 500 | 495 | 98.92 | 166 | 159 | 0 | 556.8 | 993.0 | 2758.3 | 4906.2 | 1447 | 184 | 203 | 1199 | - |
| c8g.xlarge | bifrost | 1000 | 989 | 98.93 | 314 | 326 | 0 | 594.0 | 1131.6 | 2763.7 | 4936.2 | 2862 | 341 | 354 | 1900 | - |
| c8g.xlarge | bifrost | 2000 | 337 | 16.84 | 112 | 133 | 99549 | 5858.7 | 15994.1 | 8471.1 | 18056.1 | 30000 | 388 | 406 | 5833 | crashed: out of memory |
| c8g.xlarge | agentrouter | 200 | 198 | 98.97 | 64 | 60 | 0 | 550.9 | 992.3 | 2728.9 | 4899.3 | 576 | 127 | 134 | 302 | config: extproc |
| c8g.xlarge | agentrouter | 500 | 495 | 99.02 | 142 | 152 | 0 | 550.7 | 993.1 | 2720.9 | 4899.3 | 1421 | 241 | 251 | 477 | config: extproc |
| c8g.xlarge | agentrouter | 1000 | 990 | 99.01 | 270 | 323 | 0 | 575.3 | 1027.7 | 2742.1 | 4922.7 | 2810 | 382 | 394 | 902 | config: extproc |
| c8g.xlarge | agentrouter | 2000 | 1916 | 95.81 | 561 | 4468 | 0 | 3163.3 | 33049.7 | 5284.6 | 34727.6 | 15798 | 396 | 409 | 3031 | config: extproc |
| c8g.xlarge | litellm | 200 | 117 | 58.38 | 26 | 38 | 4931 | 28292.9 | 57103.2 | 47890.0 | 59602.8 | 9096 | 355 | 374 | 6143 | crashed: out of memory |
| c8g.xlarge | litellm | 500 | 66 | 13.15 | 16 | 32 | 26008 | 41352.1 | 57687.6 | 51574.2 | 59855.7 | 27850 | 362 | 382 | 6144 | crashed: out of memory |
| c8g.xlarge | litellm | 1000 | 71 | 7.11 | 23 | 24 | 55686 | 43703.5 | 56011.7 | 51029.2 | 59498.1 | 30000 | 361 | 392 | 6144 | crashed: out of memory |
| c8g.xlarge | litellm | 2000 | 62 | 3.11 | 29 | 29 | 116206 | 42585.4 | 57329.0 | 54576.9 | 59853.1 | 30000 | 356 | 378 | 6142 | crashed: out of memory |
| c8g.xlarge | agentgateway | 200 | 198 | 98.91 | 66 | 65 | 0 | 551.3 | 992.3 | 2734.3 | 4902.6 | 575 | 29 | 31 | 88 | - |
| c8g.xlarge | agentgateway | 500 | 495 | 99.00 | 140 | 159 | 0 | 550.2 | 991.9 | 2725.6 | 4900.2 | 1414 | 67 | 71 | 190 | - |
| c8g.xlarge | agentgateway | 1000 | 990 | 99.04 | 299 | 276 | 0 | 550.0 | 992.0 | 2717.1 | 4900.2 | 2800 | 134 | 138 | 354 | - |
| c8g.xlarge | agentgateway | 2000 | 1979 | 98.96 | 628 | 622 | 0 | 550.2 | 992.3 | 2714.6 | 4890.8 | 5500 | 266 | 274 | 677 | - |

## Which LiteLLM code path served each scenario

Checked per run with a probe request: an x-litellm-rust: true response header means Rust answered (LiteLLM's Rust front door, LITELLM_RUST_FIRST, >= 1.112.0).
No header is not proof of pure Python: from 1.111, /v1/messages to an Anthropic model always makes the model call in LiteLLM's in-process Rust core, which does not set the header on Messages responses. OpenAI-format routes are Python.

| Host | Scenario | Load | Path |
|---|---|---|---|
| c7g.xlarge | lin | max | python-server |
| c7g.xlarge | lin | 3000 | python-server |
| c7g.xlarge | overhead | 500 | python-server |
| c7g.xlarge | overhead | 2000 | python-server |
| c7g.xlarge | overhead | 5000 | python-server |
| c7g.xlarge | realistic | 200 | python-server |
| c7g.xlarge | realistic | 500 | python-server |
| c7g.xlarge | realistic | 1000 | python-server |
| c7g.xlarge | realistic | 2000 | python-server |
| c7g.xlarge | largeprompt | 1000 | python-server |
| c7g.xlarge | anthropic | 2000 | python-server |
| c7i.xlarge | lin | max | python-server |
| c7i.xlarge | lin | 3000 | python-server |
| c7i.xlarge | overhead | 500 | python-server |
| c7i.xlarge | overhead | 2000 | python-server |
| c7i.xlarge | overhead | 5000 | python-server |
| c7i.xlarge | realistic | 200 | python-server |
| c7i.xlarge | realistic | 500 | python-server |
| c7i.xlarge | realistic | 1000 | python-server |
| c7i.xlarge | realistic | 2000 | python-server |
| c7i.xlarge | largeprompt | 1000 | python-server |
| c7i.xlarge | anthropic | 2000 | python-server |
| c8g.xlarge | lin | max | python-server |
| c8g.xlarge | lin | 3000 | python-server |
| c8g.xlarge | overhead | 500 | python-server |
| c8g.xlarge | overhead | 2000 | python-server |
| c8g.xlarge | overhead | 5000 | python-server |
| c8g.xlarge | realistic | 200 | python-server |
| c8g.xlarge | realistic | 500 | python-server |
| c8g.xlarge | realistic | 1000 | python-server |
| c8g.xlarge | realistic | 2000 | python-server |
| c8g.xlarge | largeprompt | 1000 | python-server |
| c8g.xlarge | anthropic | 2000 | python-server |

## Repeatability (headline tests run 3 times)

Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets.

| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |
|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | direct | lin | max | 3 | 76415 (76025-77049) | 0.28 (0.27-0.28) | 1.87 (1.84-1.90) | 100.00 (100.00-100.00) |
| c7g.xlarge | direct | lin | 3000 | 3 | 2999 (2999-2999) | 0.29 (0.29-0.29) | 0.96 (0.96-0.97) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentgateway | lin | max | 3 | 18550 (18226-18892) | 1.71 (1.67-1.74) | 2.92 (2.89-2.93) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentgateway | lin | 3000 | 3 | 2999 (2999-2999) | 1.50 (1.50-1.50) | 2.20 (2.17-2.26) | 100.00 (100.00-100.00) |
| c7g.xlarge | bifrost | lin | max | 3 | 7230 (7222-7242) | 3.79 (3.75-3.81) | 15.33 (14.79-15.96) | 100.00 (100.00-100.00) |
| c7g.xlarge | bifrost | lin | 3000 | 3 | 2999 (2999-2999) | 3.02 (3.01-3.02) | 7.87 (7.83-7.93) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentrouter | lin | max | 3 | 5263 (5234-5307) | 5.90 (5.82-5.99) | 13.04 (12.42-13.83) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentrouter | lin | 3000 | 3 | 2999 (2999-2999) | 4.91 (4.87-4.94) | 10.20 (9.79-10.60) | 100.00 (100.00-100.00) |
| c7g.xlarge | litellm | lin | max | 3 | 270 (263-278) | 80.25 (31.41-104.69) | 294.98 (230.95-415.40) | 100.00 (100.00-100.00) |
| c7g.xlarge | litellm | lin | 3000 | 3 | 268 (267-269) | 80.28 (31.89-104.58) | 313.94 (255.04-431.30) | 100.00 (100.00-100.00) |
| c7g.xlarge | direct | overhead | 5000 | 3 | 5000 (5000-5000) | 60.33 (60.32-60.35) | 61.27 (61.21-61.36) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentgateway | overhead | 5000 | 3 | 5000 (5000-5000) | 60.82 (60.81-60.83) | 62.71 (62.65-62.78) | 100.00 (100.00-100.00) |
| c7g.xlarge | bifrost | overhead | 5000 | 3 | 5000 (5000-5000) | 61.45 (61.43-61.47) | 117.42 (114.87-120.73) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentrouter | overhead | 5000 | 3 | 5000 (5000-5000) | 71.62 (71.04-72.10) | 93.51 (90.42-96.37) | 100.00 (100.00-100.00) |
| c7g.xlarge | litellm | overhead | 5000 | 3 | 251 (241-257) | 54032.37 (51239.57-58575.39) | 59170.70 (58662.52-59938.84) | 5.03 (4.82-5.15) |
| c7g.xlarge | direct | realistic | 2000 | 3 | 1980 (1980-1980) | 2732.83 (2725.49-2740.12) | 4900.29 (4899.21-4901.85) | 98.99 (98.98-99.00) |
| c7g.xlarge | agentgateway | realistic | 2000 | 3 | 1980 (1980-1981) | 2728.02 (2725.53-2731.37) | 4894.56 (4894.37-4894.73) | 99.02 (98.99-99.04) |
| c7g.xlarge | bifrost | realistic | 2000 | 3 | 270 (200-366) | 20348.83 (14059.74-26994.02) | 36997.00 (26831.28-52676.18) | 13.52 (9.99-18.31) |
| c7g.xlarge | agentrouter | realistic | 2000 | 3 | 1767 (1723-1810) | 5799.78 (5771.88-5814.85) | 58541.45 (58354.44-58645.83) | 88.36 (86.15-90.52) |
| c7g.xlarge | litellm | realistic | 2000 | 3 | 61 (53-76) | 52715.96 (51858.11-54230.01) | 59876.22 (59780.73-59932.41) | 3.01 (2.63-3.77) |
| c7i.xlarge | direct | lin | max | 3 | 77212 (76442-77899) | 0.27 (0.26-0.27) | 1.87 (1.81-1.91) | 100.00 (100.00-100.00) |
| c7i.xlarge | direct | lin | 3000 | 3 | 2999 (2999-2999) | 0.30 (0.30-0.30) | 0.91 (0.90-0.91) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentrouter | lin | max | 3 | 5328 (5315-5336) | 5.72 (5.71-5.73) | 14.50 (13.66-15.49) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentrouter | lin | 3000 | 3 | 2999 (2999-2999) | 4.50 (4.49-4.51) | 11.93 (11.47-12.41) | 100.00 (100.00-100.00) |
| c7i.xlarge | litellm | lin | max | 3 | 238 (235-242) | 104.02 (100.00-108.06) | 296.04 (289.78-299.32) | 100.00 (100.00-100.00) |
| c7i.xlarge | litellm | lin | 3000 | 3 | 238 (237-238) | 103.98 (34.30-163.64) | 357.63 (287.70-496.04) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentgateway | lin | max | 3 | 23996 (23881-24103) | 1.32 (1.32-1.33) | 2.34 (2.31-2.36) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentgateway | lin | 3000 | 3 | 2999 (2999-2999) | 1.31 (1.31-1.32) | 1.77 (1.76-1.77) | 100.00 (100.00-100.00) |
| c7i.xlarge | bifrost | lin | max | 3 | 6813 (6762-6882) | 3.93 (3.91-3.97) | 16.70 (16.50-16.93) | 100.00 (100.00-100.00) |
| c7i.xlarge | bifrost | lin | 3000 | 3 | 2999 (2999-2999) | 2.93 (2.92-2.93) | 7.75 (7.62-7.87) | 100.00 (100.00-100.00) |
| c7i.xlarge | direct | overhead | 5000 | 3 | 5000 (5000-5000) | 60.39 (60.37-60.42) | 61.20 (61.19-61.22) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentrouter | overhead | 5000 | 3 | 5000 (5000-5000) | 69.33 (69.16-69.62) | 91.36 (91.01-91.94) | 100.00 (100.00-100.00) |
| c7i.xlarge | litellm | overhead | 5000 | 3 | 190 (164-208) | 38700.82 (31397.05-43281.91) | 59238.14 (58727.89-59561.75) | 3.81 (3.28-4.17) |
| c7i.xlarge | agentgateway | overhead | 5000 | 3 | 5000 (5000-5000) | 60.90 (60.90-60.91) | 62.60 (62.52-62.65) | 100.00 (100.00-100.00) |
| c7i.xlarge | bifrost | overhead | 5000 | 3 | 5000 (5000-5000) | 61.32 (61.28-61.37) | 143.29 (139.93-145.62) | 100.00 (100.00-100.00) |
| c7i.xlarge | direct | realistic | 2000 | 3 | 1980 (1980-1981) | 2733.63 (2731.28-2736.93) | 4898.42 (4897.59-4898.90) | 99.01 (98.99-99.03) |
| c7i.xlarge | agentrouter | realistic | 2000 | 3 | 1858 (1841-1875) | 6119.64 (5940.46-6468.89) | 56796.94 (55759.89-58412.85) | 92.91 (92.04-93.77) |
| c7i.xlarge | litellm | realistic | 2000 | 3 | 51 (44-62) | 51897.93 (50206.03-53526.08) | 59867.78 (59808.59-59903.15) | 2.54 (2.22-3.11) |
| c7i.xlarge | agentgateway | realistic | 2000 | 3 | 1980 (1980-1981) | 2716.86 (2713.47-2722.40) | 4889.89 (4889.22-4890.44) | 99.02 (99.01-99.03) |
| c7i.xlarge | bifrost | realistic | 2000 | 3 | 471 (184-784) | 21381.73 (12893.88-31632.34) | 43220.35 (28906.56-58853.57) | 23.54 (9.18-39.18) |
| c8g.xlarge | direct | lin | max | 3 | 77441 (77188-77706) | 0.27 (0.27-0.27) | 1.87 (1.81-1.90) | 100.00 (100.00-100.00) |
| c8g.xlarge | direct | lin | 3000 | 3 | 2999 (2999-2999) | 0.31 (0.30-0.32) | 0.90 (0.90-0.90) | 100.00 (100.00-100.00) |
| c8g.xlarge | bifrost | lin | max | 3 | 10648 (10508-10764) | 2.59 (2.55-2.62) | 10.27 (10.06-10.59) | 100.00 (100.00-100.00) |
| c8g.xlarge | bifrost | lin | 3000 | 3 | 2999 (2999-2999) | 2.05 (2.04-2.06) | 5.86 (5.81-5.89) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentrouter | lin | max | 3 | 7236 (7130-7315) | 4.25 (4.21-4.32) | 10.26 (10.20-10.37) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentrouter | lin | 3000 | 3 | 2999 (2999-2999) | 3.81 (3.70-3.95) | 7.90 (7.29-8.47) | 100.00 (100.00-100.00) |
| c8g.xlarge | litellm | lin | max | 3 | 333 (333-333) | 76.95 (24.62-104.03) | 251.41 (198.42-357.18) | 100.00 (100.00-100.00) |
| c8g.xlarge | litellm | lin | 3000 | 3 | 327 (326-330) | 76.98 (26.29-102.46) | 249.13 (198.74-349.44) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentgateway | lin | max | 3 | 30755 (30513-31186) | 1.04 (1.02-1.04) | 1.70 (1.64-1.74) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentgateway | lin | 3000 | 3 | 2999 (2999-2999) | 0.92 (0.91-0.92) | 1.37 (1.36-1.37) | 100.00 (100.00-100.00) |
| c8g.xlarge | direct | overhead | 5000 | 3 | 5000 (5000-5000) | 60.39 (60.38-60.40) | 61.25 (61.19-61.39) | 100.00 (100.00-100.00) |
| c8g.xlarge | bifrost | overhead | 5000 | 3 | 5000 (5000-5000) | 60.95 (60.94-60.96) | 77.06 (74.95-80.74) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentrouter | overhead | 5000 | 3 | 5000 (5000-5000) | 63.95 (63.91-63.97) | 75.62 (75.12-75.97) | 100.00 (100.00-100.00) |
| c8g.xlarge | litellm | overhead | 5000 | 3 | 285 (278-292) | 49890.96 (46145.47-54770.59) | 59556.99 (59474.24-59654.19) | 5.69 (5.56-5.84) |
| c8g.xlarge | agentgateway | overhead | 5000 | 3 | 5000 (5000-5000) | 60.84 (60.83-60.85) | 62.14 (62.02-62.38) | 100.00 (100.00-100.00) |
| c8g.xlarge | direct | realistic | 2000 | 3 | 1980 (1979-1981) | 2725.16 (2721.42-2727.05) | 4898.49 (4897.27-4899.25) | 99.01 (98.97-99.03) |
| c8g.xlarge | bifrost | realistic | 2000 | 3 | 346 (258-443) | 9448.86 (8166.74-11708.73) | 21179.56 (15856.03-29626.55) | 17.31 (12.93-22.17) |
| c8g.xlarge | agentrouter | realistic | 2000 | 3 | 1881 (1853-1916) | 5219.79 (5004.70-5370.05) | 30942.25 (24352.92-34727.60) | 94.06 (92.67-95.81) |
| c8g.xlarge | litellm | realistic | 2000 | 3 | 77 (62-89) | 51967.19 (49958.92-54576.90) | 59802.97 (59698.24-59857.61) | 3.88 (3.11-4.46) |
| c8g.xlarge | agentgateway | realistic | 2000 | 3 | 1980 (1979-1980) | 2712.88 (2706.30-2717.75) | 4890.35 (4888.21-4892.09) | 98.99 (98.96-99.01) |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|
| c7g.xlarge | arm64 | 0.1887 | agentgateway | 5000 | 0.010 |
| c7g.xlarge | arm64 | 0.1887 | agentrouter | 5000 | 0.010 |
| c7g.xlarge | arm64 | 0.1887 | bifrost | 5000 | 0.010 |
| c7g.xlarge | arm64 | 0.1887 | litellm | none | n/a |
| c7i.xlarge | x86_64 | 0.2331 | agentgateway | 5000 | 0.013 |
| c7i.xlarge | x86_64 | 0.2331 | agentrouter | 5000 | 0.013 |
| c7i.xlarge | x86_64 | 0.2331 | bifrost | 5000 | 0.013 |
| c7i.xlarge | x86_64 | 0.2331 | litellm | none | n/a |
| c8g.xlarge | arm64 | 0.2076 | agentgateway | 5000 | 0.012 |
| c8g.xlarge | arm64 | 0.2076 | agentrouter | 5000 | 0.012 |
| c8g.xlarge | arm64 | 0.2076 | bifrost | 5000 | 0.012 |
| c8g.xlarge | arm64 | 0.2076 | litellm | none | n/a |

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c7g.xlarge | 75 | 6 / 97 | 9 | bifrost realistic 2000 r1 (oom), bifrost realistic 2000 r2 (oom), bifrost realistic 2000 r3 (oom), litellm realistic 200 r1 (oom) |
| c7i.xlarge | 75 | 5 / 47 | 10 | bifrost realistic 2000 r1 (oom), bifrost realistic 2000 r3 (oom) |
| c8g.xlarge | 75 | 5 / 97 | 7 | bifrost realistic 2000 r1 (oom), bifrost realistic 2000 r2 (oom), bifrost realistic 2000 r3 (oom), litellm realistic 200 r1 (oom), litellm realistic 500 r1 (oom), litellm realistic 1000 r1 (oom), litellm realistic 2000 r1 (oom), litellm realistic 2000 r2 (oom), litellm realistic 2000 r3 (oom) |

Mock LLM peak CPU across all runs: 748% of 1600% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
