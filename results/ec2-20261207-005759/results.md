# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261207-005759

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.4xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Lin Sun's method (fortio, 32 connections, instant mock, 1 KB)

| Host | Gateway | Test | Throughput (req/s) | p50 ms | p90 ms | p99 ms | Success % | Avg CPU % | Peak CPU % | Avg mem MiB | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | direct | max, 3 s, /v1/messages | 82510 | 0.26 | 0.95 | 1.70 | 100.00 | - | - | - | - | - |
| c7g.xlarge | direct | 3000 QPS, 30 s, /v1/messages | 2999 | 0.24 | 0.54 | 0.88 | 100.00 | - | - | - | - | - |
| c7g.xlarge | agentgateway | max, 3 s, /v1/messages | 19077 | 1.67 | 2.30 | 2.82 | 100.00 | 184 | 378 | 20 | 22 | - |
| c7g.xlarge | agentgateway | 3000 QPS, 30 s, /v1/messages | 2999 | 1.45 | 1.74 | 1.96 | 100.00 | 56 | 62 | 20 | 20 | - |
| c7g.xlarge | bifrost | max, 3 s, /v1/messages | 7070 | 3.89 | 7.94 | 15.73 | 100.00 | 193 | 398 | 571 | 649 | - |
| c7g.xlarge | bifrost | 3000 QPS, 30 s, /v1/messages | 2999 | 3.01 | 4.20 | 7.60 | 100.00 | 156 | 179 | 619 | 668 | - |
| c7g.xlarge | litellm | max, 3 s, /v1/messages | 2765 | 11.22 | 16.55 | 22.95 | 100.00 | 128 | 258 | 5520 | 5522 | - |
| c7g.xlarge | litellm | 3000 QPS, 30 s, /v1/messages | 2713 | 11.48 | 16.88 | 23.15 | 100.00 | 231 | 269 | 5537 | 5538 | - |
| c7i.xlarge | direct | max, 3 s, /v1/messages | 83200 | 0.25 | 0.94 | 1.67 | 100.00 | - | - | - | - | - |
| c7i.xlarge | direct | 3000 QPS, 30 s, /v1/messages | 2999 | 0.23 | 0.50 | 0.86 | 100.00 | - | - | - | - | - |
| c7i.xlarge | litellm | max, 3 s, /v1/messages | 2990 | 10.57 | 14.71 | 18.41 | 100.00 | 150 | 303 | 5479 | 5481 | - |
| c7i.xlarge | litellm | 3000 QPS, 30 s, /v1/messages | 2845 | 11.00 | 15.49 | 19.55 | 100.00 | 273 | 301 | 5484 | 5485 | - |
| c7i.xlarge | agentgateway | max, 3 s, /v1/messages | 26565 | 1.19 | 1.60 | 1.99 | 100.00 | 179 | 360 | 18 | 20 | - |
| c7i.xlarge | agentgateway | 3000 QPS, 30 s, /v1/messages | 2999 | 1.30 | 1.55 | 1.75 | 100.00 | 41 | 45 | 18 | 19 | - |
| c7i.xlarge | bifrost | max, 3 s, /v1/messages | 6664 | 4.06 | 8.53 | 16.89 | 100.00 | 232 | 399 | 578 | 677 | - |
| c7i.xlarge | bifrost | 3000 QPS, 30 s, /v1/messages | 2999 | 3.11 | 4.38 | 7.92 | 100.00 | 159 | 181 | 589 | 635 | - |
| c8g.xlarge | direct | max, 3 s, /v1/messages | 83080 | 0.25 | 0.94 | 1.68 | 100.00 | - | - | - | - | - |
| c8g.xlarge | direct | 3000 QPS, 30 s, /v1/messages | 2999 | 0.22 | 0.49 | 0.84 | 100.00 | - | - | - | - | - |
| c8g.xlarge | bifrost | max, 3 s, /v1/messages | 10113 | 2.26 | 4.39 | 9.27 | 100.00 | 166 | 398 | 554 | 680 | - |
| c8g.xlarge | bifrost | 3000 QPS, 30 s, /v1/messages | 2999 | 2.09 | 2.90 | 5.42 | 100.00 | 108 | 128 | 589 | 641 | - |
| c8g.xlarge | litellm | max, 3 s, /v1/messages | 3812 | 8.11 | 12.10 | 15.98 | 100.00 | 148 | 254 | 5522 | 5523 | - |
| c8g.xlarge | litellm | 3000 QPS, 30 s, /v1/messages | 2999 | 4.12 | 6.35 | 7.56 | 100.00 | 177 | 199 | 5532 | 5533 | - |
| c8g.xlarge | agentgateway | max, 3 s, /v1/messages | 32235 | 0.98 | 1.27 | 1.66 | 100.00 | 179 | 365 | 21 | 23 | - |
| c8g.xlarge | agentgateway | 3000 QPS, 30 s, /v1/messages | 2999 | 0.95 | 1.15 | 1.39 | 100.00 | 33 | 37 | 19 | 20 | - |

## Anthropic Messages API (/v1/messages, 60 ms mock, 1 KB, fixed rate)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | agentgateway | 500 | 500 | 100.00 | 60.73 | 61.56 | +0.50 | +0.39 | 16 | 17 | 19 | 0.105 | - |
| c7g.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.94 | 61.56 | +0.44 | +0.42 | 60 | 62 | 55 | 0.026 | - |
| c7g.xlarge | agentgateway | 5000 | 5000 | 100.00 | 60.81 | 62.15 | +0.43 | +0.94 | 138 | 143 | 137 | 0.010 | - |
| c7g.xlarge | bifrost | 500 | 500 | 100.00 | 61.04 | 61.89 | +0.81 | +0.72 | 39 | 49 | 593 | 0.105 | - |
| c7g.xlarge | bifrost | 2000 | 2000 | 100.00 | 60.99 | 62.49 | +0.50 | +1.35 | 145 | 149 | 771 | 0.026 | - |
| c7g.xlarge | bifrost | 5000 | 5000 | 100.00 | 61.56 | 117.82 | +1.18 | +56.61 | 310 | 333 | 1760 | 0.010 | - |
| c7g.xlarge | litellm | 500 | 500 | 100.00 | 61.50 | 62.26 | +1.27 | +1.09 | 54 | 56 | 5526 | 0.105 | - |
| c7g.xlarge | litellm | 2000 | 2000 | 100.00 | 62.02 | 65.19 | +1.52 | +4.06 | 210 | 214 | 5617 | 0.026 | - |
| c7g.xlarge | litellm | 5000 | 0 | 0.00 | 0.00 | 0.00 | n/a | n/a | 99 | 101 | 2344 | n/a | crashed: out of memory |
| c7i.xlarge | litellm | 500 | 500 | 100.00 | 61.54 | 62.49 | +1.31 | +1.32 | 46 | 47 | 5490 | 0.129 | - |
| c7i.xlarge | litellm | 2000 | 2000 | 100.00 | 61.70 | 63.27 | +1.17 | +2.16 | 215 | 220 | 5546 | 0.032 | - |
| c7i.xlarge | litellm | 5000 | 0 | 0.00 | 0.00 | 0.00 | n/a | n/a | 99 | 101 | 2337 | n/a | crashed: out of memory |
| c7i.xlarge | agentgateway | 500 | 500 | 100.00 | 61.01 | 62.02 | +0.78 | +0.86 | 14 | 15 | 28 | 0.129 | - |
| c7i.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.81 | 61.56 | +0.28 | +0.45 | 44 | 45 | 57 | 0.032 | - |
| c7i.xlarge | agentgateway | 5000 | 5000 | 100.00 | 60.89 | 62.64 | +0.51 | +1.42 | 103 | 106 | 188 | 0.013 | - |
| c7i.xlarge | bifrost | 500 | 500 | 100.00 | 61.18 | 62.18 | +0.95 | +1.01 | 39 | 49 | 585 | 0.129 | - |
| c7i.xlarge | bifrost | 2000 | 2000 | 100.00 | 60.99 | 62.09 | +0.46 | +0.97 | 147 | 160 | 709 | 0.032 | - |
| c7i.xlarge | bifrost | 5000 | 5000 | 100.00 | 61.57 | 148.85 | +1.19 | +87.63 | 324 | 348 | 1578 | 0.013 | - |
| c8g.xlarge | bifrost | 500 | 500 | 100.00 | 60.97 | 61.80 | +0.74 | +0.64 | 27 | 35 | 601 | 0.115 | - |
| c8g.xlarge | bifrost | 2000 | 2000 | 100.00 | 60.99 | 65.05 | +0.47 | +4.00 | 102 | 106 | 749 | 0.029 | - |
| c8g.xlarge | bifrost | 5000 | 5000 | 100.00 | 61.04 | 87.03 | +0.63 | +25.76 | 231 | 244 | 1289 | 0.012 | - |
| c8g.xlarge | litellm | 500 | 500 | 100.00 | 61.39 | 62.08 | +1.16 | +0.91 | 37 | 39 | 5533 | 0.115 | - |
| c8g.xlarge | litellm | 2000 | 2000 | 100.00 | 61.43 | 62.49 | +0.91 | +1.43 | 146 | 148 | 5594 | 0.029 | - |
| c8g.xlarge | litellm | 5000 | 0 | 0.00 | 0.00 | 0.00 | n/a | n/a | 99 | 100 | 2339 | n/a | crashed: out of memory |
| c8g.xlarge | agentgateway | 500 | 500 | 100.00 | 60.71 | 61.55 | +0.49 | +0.38 | 9 | 10 | 26 | 0.115 | - |
| c8g.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.97 | 61.58 | +0.44 | +0.53 | 35 | 36 | 49 | 0.029 | - |
| c8g.xlarge | agentgateway | 5000 | 5000 | 100.00 | 60.80 | 61.94 | +0.38 | +0.66 | 83 | 86 | 145 | 0.012 | - |

## Realistic on the Anthropic Messages API (/v1/messages) (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)

The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over.

| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | direct | 200 | 198 | 99.00 | 60 | 60 | 0 | 545.7 | 991.0 | 2714.1 | 4897.4 | 576 | - | - | - | - |
| c7g.xlarge | direct | 500 | 495 | 99.05 | 134 | 150 | 0 | 553.2 | 992.4 | 2742.6 | 4904.6 | 1412 | - | - | - | - |
| c7g.xlarge | direct | 1000 | 990 | 99.00 | 308 | 291 | 0 | 551.4 | 991.5 | 2734.0 | 4898.5 | 2783 | - | - | - | - |
| c7g.xlarge | direct | 2000 | 1980 | 98.99 | 573 | 638 | 0 | 549.8 | 991.5 | 2724.9 | 4897.6 | 5527 | - | - | - | - |
| c7g.xlarge | agentgateway | 200 | 198 | 99.06 | 59 | 54 | 0 | 558.0 | 992.4 | 2761.9 | 4904.7 | 583 | 39 | 41 | 90 | - |
| c7g.xlarge | agentgateway | 500 | 495 | 99.02 | 151 | 143 | 0 | 553.7 | 992.6 | 2741.5 | 4903.0 | 1406 | 92 | 96 | 194 | - |
| c7g.xlarge | agentgateway | 1000 | 990 | 99.03 | 280 | 302 | 0 | 551.1 | 992.7 | 2724.5 | 4904.0 | 2788 | 180 | 187 | 364 | - |
| c7g.xlarge | agentgateway | 2000 | 1981 | 99.03 | 588 | 579 | 0 | 550.2 | 992.9 | 2715.2 | 4892.1 | 5512 | 339 | 352 | 670 | - |
| c7g.xlarge | bifrost | 200 | 198 | 98.97 | 64 | 59 | 0 | 547.7 | 992.8 | 2712.4 | 4903.1 | 582 | 101 | 114 | 743 | - |
| c7g.xlarge | bifrost | 500 | 495 | 98.98 | 152 | 153 | 0 | 556.8 | 997.2 | 2740.2 | 4906.0 | 1419 | 232 | 253 | 1369 | - |
| c7g.xlarge | bifrost | 1000 | 990 | 98.96 | 316 | 310 | 0 | 717.0 | 1356.7 | 2870.1 | 5085.4 | 3068 | 394 | 401 | 1962 | - |
| c7g.xlarge | bifrost | 2000 | 414 | 20.68 | 136 | 139 | 94906 | 17881.1 | 44388.5 | 22106.6 | 45597.1 | 30000 | 390 | 413 | 6144 | crashed: out of memory |
| c7g.xlarge | litellm | 200 | 200 | 100.00 | 0 | 0 | 0 | 552.8 | 1427.4 | 2733.1 | 4916.0 | 587 | 65 | 68 | 5620 | - |
| c7g.xlarge | litellm | 500 | 500 | 100.00 | 0 | 0 | 0 | 561.2 | 1000.8 | 2769.2 | 4916.7 | 1444 | 148 | 154 | 5758 | - |
| c7g.xlarge | litellm | 1000 | 1000 | 100.00 | 0 | 0 | 0 | 611.3 | 1388.0 | 2876.5 | 5050.6 | 3218 | 291 | 304 | 6035 | - |
| c7g.xlarge | litellm | 2000 | 0 | 0.00 | 0 | 0 | 120000 | 0.0 | 0.0 | 0.0 | 0.0 | 10325 | 149 | 211 | 3767 | crashed: out of memory |
| c7i.xlarge | direct | 200 | 198 | 98.98 | 65 | 57 | 0 | 556.9 | 993.1 | 2766.7 | 4908.5 | 581 | - | - | - | - |
| c7i.xlarge | direct | 500 | 495 | 99.00 | 143 | 157 | 0 | 548.4 | 993.0 | 2719.9 | 4907.8 | 1406 | - | - | - | - |
| c7i.xlarge | direct | 1000 | 990 | 99.00 | 278 | 322 | 0 | 554.1 | 991.9 | 2746.9 | 4901.0 | 2800 | - | - | - | - |
| c7i.xlarge | direct | 2000 | 1979 | 98.95 | 652 | 608 | 0 | 547.8 | 991.5 | 2714.7 | 4897.1 | 5496 | - | - | - | - |
| c7i.xlarge | litellm | 200 | 200 | 100.00 | 0 | 0 | 0 | 555.0 | 1000.9 | 2749.4 | 4914.7 | 588 | 57 | 61 | 5572 | - |
| c7i.xlarge | litellm | 500 | 500 | 100.00 | 0 | 0 | 0 | 557.7 | 1229.2 | 2757.2 | 4917.4 | 1431 | 148 | 157 | 5705 | - |
| c7i.xlarge | litellm | 1000 | 1000 | 100.00 | 0 | 0 | 0 | 570.6 | 1185.0 | 2777.0 | 4941.7 | 2944 | 313 | 332 | 5940 | - |
| c7i.xlarge | litellm | 2000 | 0 | 0.00 | 0 | 0 | 120000 | 0.0 | 0.0 | 0.0 | 0.0 | 11569 | 99 | 100 | 2329 | crashed: out of memory |
| c7i.xlarge | agentgateway | 200 | 198 | 98.93 | 60 | 68 | 0 | 547.7 | 991.3 | 2710.3 | 4898.0 | 571 | 29 | 31 | 104 | - |
| c7i.xlarge | agentgateway | 500 | 495 | 98.98 | 147 | 158 | 0 | 547.8 | 991.8 | 2708.8 | 4897.6 | 1393 | 73 | 79 | 195 | - |
| c7i.xlarge | agentgateway | 1000 | 990 | 98.99 | 309 | 295 | 0 | 552.1 | 992.8 | 2733.4 | 4902.8 | 2787 | 144 | 153 | 371 | - |
| c7i.xlarge | agentgateway | 2000 | 1980 | 99.00 | 597 | 605 | 0 | 552.0 | 992.7 | 2724.3 | 4892.0 | 5522 | 288 | 303 | 706 | - |
| c7i.xlarge | bifrost | 200 | 198 | 98.99 | 55 | 66 | 0 | 555.4 | 994.9 | 2753.4 | 4914.0 | 574 | 96 | 116 | 744 | - |
| c7i.xlarge | bifrost | 500 | 495 | 99.03 | 146 | 146 | 0 | 560.8 | 1000.9 | 2744.5 | 4910.3 | 1419 | 233 | 257 | 1180 | - |
| c7i.xlarge | bifrost | 1000 | 990 | 98.98 | 308 | 303 | 0 | 849.3 | 1550.6 | 2967.7 | 5224.2 | 3133 | 395 | 404 | 2007 | - |
| c7i.xlarge | bifrost | 2000 | 470 | 23.51 | 144 | 167 | 91476 | 13864.8 | 50929.6 | 18381.3 | 52981.0 | 30000 | 393 | 407 | 5895 | crashed: out of memory |
| c8g.xlarge | direct | 200 | 198 | 99.01 | 65 | 54 | 0 | 543.5 | 989.9 | 2705.1 | 4890.4 | 574 | - | - | - | - |
| c8g.xlarge | direct | 500 | 494 | 98.88 | 161 | 175 | 0 | 551.2 | 991.4 | 2731.4 | 4900.0 | 1411 | - | - | - | - |
| c8g.xlarge | direct | 1000 | 990 | 99.00 | 297 | 300 | 0 | 551.4 | 991.6 | 2733.5 | 4898.6 | 2780 | - | - | - | - |
| c8g.xlarge | direct | 2000 | 1980 | 99.02 | 582 | 600 | 0 | 547.5 | 992.0 | 2713.8 | 4899.7 | 5493 | - | - | - | - |
| c8g.xlarge | bifrost | 200 | 198 | 99.07 | 68 | 44 | 0 | 549.9 | 993.2 | 2725.0 | 4905.0 | 577 | 75 | 87 | 742 | - |
| c8g.xlarge | bifrost | 500 | 495 | 99.07 | 145 | 135 | 0 | 551.2 | 993.7 | 2718.4 | 4910.7 | 1395 | 177 | 193 | 1206 | - |
| c8g.xlarge | bifrost | 1000 | 990 | 99.00 | 291 | 308 | 0 | 593.2 | 1101.0 | 2774.9 | 4931.1 | 2893 | 336 | 351 | 1865 | - |
| c8g.xlarge | bifrost | 2000 | 327 | 16.34 | 121 | 122 | 100150 | 5454.1 | 15115.6 | 7911.5 | 16546.4 | 30000 | 394 | 411 | 5933 | crashed: out of memory |
| c8g.xlarge | litellm | 200 | 200 | 100.00 | 0 | 0 | 0 | 552.1 | 1001.8 | 2731.7 | 4920.2 | 585 | 49 | 52 | 5627 | - |
| c8g.xlarge | litellm | 500 | 500 | 100.00 | 0 | 0 | 0 | 554.1 | 1002.0 | 2743.6 | 4917.1 | 1428 | 113 | 117 | 5756 | - |
| c8g.xlarge | litellm | 1000 | 1000 | 100.00 | 0 | 0 | 0 | 552.2 | 1001.4 | 2721.3 | 4916.4 | 2825 | 225 | 232 | 5977 | - |
| c8g.xlarge | litellm | 2000 | 0 | 0.00 | 0 | 0 | 120000 | 0.0 | 0.0 | 0.0 | 0.0 | 10035 | 99 | 100 | 2342 | crashed: out of memory |
| c8g.xlarge | agentgateway | 200 | 197 | 98.73 | 75 | 77 | 0 | 557.4 | 992.9 | 2760.3 | 4904.6 | 580 | 26 | 28 | 89 | - |
| c8g.xlarge | agentgateway | 500 | 495 | 99.10 | 133 | 138 | 0 | 547.0 | 991.6 | 2705.6 | 4897.4 | 1413 | 65 | 69 | 195 | - |
| c8g.xlarge | agentgateway | 1000 | 991 | 99.09 | 283 | 263 | 0 | 551.1 | 991.9 | 2727.8 | 4898.8 | 2798 | 127 | 131 | 362 | - |
| c8g.xlarge | agentgateway | 2000 | 1980 | 99.00 | 575 | 622 | 0 | 553.7 | 992.7 | 2732.6 | 4893.2 | 5513 | 255 | 263 | 692 | - |

## Which LiteLLM code path served each scenario

Checked per run with a probe request: an x-litellm-rust: true response header means Rust answered (LiteLLM's Rust front door, LITELLM_RUST_FIRST, >= 1.112.0).
No header is not proof of pure Python: from 1.111, /v1/messages to an Anthropic model always makes the model call in LiteLLM's in-process Rust core, which does not set the header on Messages responses. OpenAI-format routes are Python.

| Host | Scenario | Load | Path |
|---|---|---|---|
| c7g.xlarge | linanthropic | max | rust-gateway |
| c7g.xlarge | linanthropic | 3000 | rust-gateway |
| c7g.xlarge | anthropic | 500 | rust-gateway |
| c7g.xlarge | anthropic | 2000 | rust-gateway |
| c7g.xlarge | anthropic | 5000 | python-server |
| c7g.xlarge | realisticanthropic | 200 | rust-gateway |
| c7g.xlarge | realisticanthropic | 500 | rust-gateway |
| c7g.xlarge | realisticanthropic | 1000 | rust-gateway |
| c7g.xlarge | realisticanthropic | 2000 | python-server |
| c7i.xlarge | linanthropic | max | rust-gateway |
| c7i.xlarge | linanthropic | 3000 | rust-gateway |
| c7i.xlarge | anthropic | 500 | rust-gateway |
| c7i.xlarge | anthropic | 2000 | rust-gateway |
| c7i.xlarge | anthropic | 5000 | python-server |
| c7i.xlarge | realisticanthropic | 200 | rust-gateway |
| c7i.xlarge | realisticanthropic | 500 | rust-gateway |
| c7i.xlarge | realisticanthropic | 1000 | rust-gateway |
| c7i.xlarge | realisticanthropic | 2000 | python-server |
| c8g.xlarge | linanthropic | max | rust-gateway |
| c8g.xlarge | linanthropic | 3000 | rust-gateway |
| c8g.xlarge | anthropic | 500 | rust-gateway |
| c8g.xlarge | anthropic | 2000 | rust-gateway |
| c8g.xlarge | anthropic | 5000 | python-server |
| c8g.xlarge | realisticanthropic | 200 | rust-gateway |
| c8g.xlarge | realisticanthropic | 500 | rust-gateway |
| c8g.xlarge | realisticanthropic | 1000 | rust-gateway |
| c8g.xlarge | realisticanthropic | 2000 | python-server |

## Repeatability (headline tests run 3 times)

Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets.

| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |
|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | direct | linanthropic | max | 3 | 82033 (81554-82510) | 0.26 (0.26-0.26) | 1.71 (1.70-1.72) | 100.00 (100.00-100.00) |
| c7g.xlarge | direct | linanthropic | 3000 | 3 | 2999 (2999-2999) | 0.24 (0.23-0.24) | 0.87 (0.87-0.88) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentgateway | linanthropic | max | 3 | 19059 (18820-19279) | 1.66 (1.64-1.67) | 2.87 (2.82-2.97) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentgateway | linanthropic | 3000 | 3 | 2999 (2999-2999) | 1.45 (1.45-1.45) | 1.97 (1.96-1.98) | 100.00 (100.00-100.00) |
| c7g.xlarge | bifrost | linanthropic | max | 3 | 7120 (7070-7154) | 3.88 (3.86-3.89) | 15.00 (14.52-15.73) | 100.00 (100.00-100.00) |
| c7g.xlarge | bifrost | linanthropic | 3000 | 3 | 2999 (2999-2999) | 3.02 (3.01-3.03) | 7.47 (7.34-7.60) | 100.00 (100.00-100.00) |
| c7g.xlarge | litellm | linanthropic | max | 3 | 2740 (2708-2765) | 11.36 (11.22-11.53) | 22.92 (22.56-23.26) | 100.00 (100.00-100.00) |
| c7g.xlarge | litellm | linanthropic | 3000 | 3 | 2724 (2713-2734) | 11.44 (11.41-11.48) | 23.02 (22.83-23.15) | 100.00 (100.00-100.00) |
| c7g.xlarge | direct | realisticanthropic | 2000 | 3 | 1980 (1980-1981) | 2730.20 (2724.90-2733.91) | 4898.24 (4897.62-4898.90) | 99.01 (98.99-99.06) |
| c7g.xlarge | agentgateway | realisticanthropic | 2000 | 3 | 1980 (1978-1981) | 2721.12 (2715.24-2725.24) | 4893.94 (4892.12-4895.05) | 98.99 (98.91-99.04) |
| c7g.xlarge | bifrost | realisticanthropic | 2000 | 3 | 370 (280-417) | 19083.94 (16130.55-22106.64) | 40062.87 (32262.55-45597.13) | 18.51 (14.00-20.84) |
| c7g.xlarge | litellm | realisticanthropic | 2000 | 3 | 0 (0-0) | 0.00 (0.00-0.00) | 0.00 (0.00-0.00) | 0.00 (0.00-0.00) |
| c7i.xlarge | direct | linanthropic | max | 3 | 82579 (81791-83200) | 0.25 (0.25-0.26) | 1.71 (1.67-1.73) | 100.00 (100.00-100.00) |
| c7i.xlarge | direct | linanthropic | 3000 | 3 | 2999 (2999-2999) | 0.23 (0.23-0.23) | 0.86 (0.86-0.86) | 100.00 (100.00-100.00) |
| c7i.xlarge | litellm | linanthropic | max | 3 | 2938 (2876-2990) | 10.74 (10.57-10.93) | 18.90 (18.41-19.43) | 100.00 (100.00-100.00) |
| c7i.xlarge | litellm | linanthropic | 3000 | 3 | 2860 (2845-2887) | 10.98 (10.91-11.02) | 19.46 (19.30-19.55) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentgateway | linanthropic | max | 3 | 26547 (25867-27208) | 1.19 (1.16-1.22) | 2.04 (1.97-2.16) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentgateway | linanthropic | 3000 | 3 | 2999 (2999-2999) | 1.31 (1.30-1.31) | 1.75 (1.75-1.75) | 100.00 (100.00-100.00) |
| c7i.xlarge | bifrost | linanthropic | max | 3 | 6618 (6502-6688) | 4.08 (4.06-4.12) | 16.97 (16.80-17.23) | 100.00 (100.00-100.00) |
| c7i.xlarge | bifrost | linanthropic | 3000 | 3 | 2999 (2999-2999) | 3.12 (3.11-3.13) | 7.93 (7.92-7.94) | 100.00 (100.00-100.00) |
| c7i.xlarge | direct | realisticanthropic | 2000 | 3 | 1979 (1979-1980) | 2721.06 (2714.70-2729.95) | 4898.52 (4897.13-4899.92) | 98.96 (98.95-98.99) |
| c7i.xlarge | litellm | realisticanthropic | 2000 | 3 | 0 (0-0) | 0.00 (0.00-0.00) | 0.00 (0.00-0.00) | 0.00 (0.00-0.00) |
| c7i.xlarge | agentgateway | realisticanthropic | 2000 | 3 | 1979 (1979-1980) | 2722.22 (2718.88-2724.32) | 4892.03 (4891.81-4892.27) | 98.97 (98.94-99.00) |
| c7i.xlarge | bifrost | realisticanthropic | 2000 | 3 | 385 (270-470) | 21008.77 (16693.68-27951.31) | 47973.24 (33250.44-57688.29) | 19.26 (13.49-23.51) |
| c8g.xlarge | direct | linanthropic | max | 3 | 82862 (82378-83127) | 0.25 (0.25-0.25) | 1.72 (1.68-1.76) | 100.00 (100.00-100.00) |
| c8g.xlarge | direct | linanthropic | 3000 | 3 | 2999 (2999-2999) | 0.23 (0.22-0.23) | 0.85 (0.84-0.86) | 100.00 (100.00-100.00) |
| c8g.xlarge | bifrost | linanthropic | max | 3 | 9882 (8736-10797) | 2.31 (2.12-2.55) | 9.28 (8.78-9.80) | 100.00 (100.00-100.00) |
| c8g.xlarge | bifrost | linanthropic | 3000 | 3 | 2999 (2999-2999) | 2.07 (2.06-2.09) | 5.40 (5.33-5.46) | 100.00 (100.00-100.00) |
| c8g.xlarge | litellm | linanthropic | max | 3 | 3817 (3805-3835) | 8.11 (8.06-8.17) | 15.94 (15.85-15.98) | 100.00 (100.00-100.00) |
| c8g.xlarge | litellm | linanthropic | 3000 | 3 | 2999 (2999-2999) | 4.11 (4.08-4.12) | 7.39 (7.21-7.56) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentgateway | linanthropic | max | 3 | 32613 (32235-33067) | 0.97 (0.96-0.98) | 1.60 (1.55-1.66) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentgateway | linanthropic | 3000 | 3 | 2999 (2999-2999) | 0.95 (0.94-0.95) | 1.38 (1.38-1.39) | 100.00 (100.00-100.00) |
| c8g.xlarge | direct | realisticanthropic | 2000 | 3 | 1980 (1979-1980) | 2721.82 (2713.77-2733.69) | 4899.16 (4898.72-4899.69) | 98.99 (98.95-99.02) |
| c8g.xlarge | bifrost | realisticanthropic | 2000 | 3 | 482 (327-654) | 12133.93 (7911.45-18147.80) | 29310.60 (16546.40-45812.76) | 24.11 (16.34-32.68) |
| c8g.xlarge | litellm | realisticanthropic | 2000 | 3 | 0 (0-0) | 0.00 (0.00-0.00) | 0.00 (0.00-0.00) | 0.00 (0.00-0.00) |
| c8g.xlarge | agentgateway | realisticanthropic | 2000 | 3 | 1980 (1979-1981) | 2729.91 (2728.06-2732.60) | 4892.24 (4891.06-4893.20) | 99.00 (98.97-99.03) |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c7g.xlarge | 45 | 8 / 83 | 0 | litellm anthropic 5000 r1 (oom), bifrost realisticanthropic 2000 r1 (oom), bifrost realisticanthropic 2000 r2 (oom), bifrost realisticanthropic 2000 r3 (oom), litellm realisticanthropic 2000 r1 (oom), litellm realisticanthropic 2000 r2 (oom), litellm realisticanthropic 2000 r3 (oom) |
| c7i.xlarge | 45 | 15 / 104 | 0 | litellm anthropic 5000 r1 (oom), litellm realisticanthropic 2000 r1 (oom), litellm realisticanthropic 2000 r2 (oom), litellm realisticanthropic 2000 r3 (oom), bifrost realisticanthropic 2000 r1 (oom), bifrost realisticanthropic 2000 r2 (oom), bifrost realisticanthropic 2000 r3 (oom) |
| c8g.xlarge | 45 | 5 / 64 | 0 | litellm anthropic 5000 r1 (oom), bifrost realisticanthropic 2000 r1 (oom), bifrost realisticanthropic 2000 r2 (oom), bifrost realisticanthropic 2000 r3 (oom), litellm realisticanthropic 2000 r1 (oom), litellm realisticanthropic 2000 r2 (oom), litellm realisticanthropic 2000 r3 (oom) |

Mock LLM peak CPU across all runs: 770% of 1600% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
