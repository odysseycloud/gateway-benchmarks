# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261203-001616

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.4xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Lin Sun's method (fortio, 32 connections, instant mock, 1 KB)

| Host | Gateway | Test | Throughput (req/s) | p50 ms | p90 ms | p99 ms | Success % | Avg CPU % | Peak CPU % | Avg mem MiB | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | direct | max, 3 s, /v1/messages | 83425 | 0.26 | 0.93 | 1.66 | 100.00 | - | - | - | - | - |
| c7g.xlarge | direct | 3000 QPS, 30 s, /v1/messages | 2999 | 0.23 | 0.52 | 0.86 | 100.00 | - | - | - | - | - |
| c7g.xlarge | agentgateway | max, 3 s, /v1/messages | 20231 | 1.58 | 2.11 | 2.51 | 100.00 | 271 | 377 | 19 | 20 | - |
| c7g.xlarge | agentgateway | 3000 QPS, 30 s, /v1/messages | 2999 | 1.47 | 1.74 | 1.96 | 100.00 | 55 | 59 | 18 | 18 | - |
| c7g.xlarge | bifrost | max, 3 s, /v1/messages | 6982 | 3.96 | 7.88 | 15.37 | 100.00 | 287 | 396 | 616 | 642 | - |
| c7g.xlarge | bifrost | 3000 QPS, 30 s, /v1/messages | 2999 | 3.15 | 4.33 | 7.42 | 100.00 | 162 | 174 | 633 | 675 | - |
| c7g.xlarge | litellm | max, 3 s, /v1/messages | 2681 | 11.58 | 17.12 | 23.42 | 100.00 | 189 | 257 | 5530 | 5530 | - |
| c7g.xlarge | litellm | 3000 QPS, 30 s, /v1/messages | 2668 | 11.66 | 17.18 | 23.41 | 100.00 | 245 | 267 | 5528 | 5529 | - |
| c7i.xlarge | direct | max, 3 s, /v1/messages | 84376 | 0.25 | 0.93 | 1.65 | 100.00 | - | - | - | - | - |
| c7i.xlarge | direct | 3000 QPS, 30 s, /v1/messages | 2999 | 0.23 | 0.49 | 0.85 | 100.00 | - | - | - | - | - |
| c7i.xlarge | litellm | max, 3 s, /v1/messages | 2933 | 10.79 | 15.03 | 19.04 | 100.00 | 178 | 298 | 5475 | 5476 | - |
| c7i.xlarge | litellm | 3000 QPS, 30 s, /v1/messages | 2910 | 10.74 | 15.10 | 19.01 | 100.00 | 273 | 301 | 5476 | 5477 | - |
| c7i.xlarge | agentgateway | max, 3 s, /v1/messages | 28681 | 1.10 | 1.44 | 1.81 | 100.00 | 211 | 358 | 18 | 19 | - |
| c7i.xlarge | agentgateway | 3000 QPS, 30 s, /v1/messages | 2999 | 1.27 | 1.51 | 1.68 | 100.00 | 38 | 40 | 17 | 18 | - |
| c7i.xlarge | bifrost | max, 3 s, /v1/messages | 6624 | 4.11 | 8.52 | 16.73 | 100.00 | 287 | 394 | 597 | 677 | - |
| c7i.xlarge | bifrost | 3000 QPS, 30 s, /v1/messages | 2999 | 3.14 | 4.40 | 7.94 | 100.00 | 168 | 184 | 590 | 626 | - |
| c8g.xlarge | direct | max, 3 s, /v1/messages | 82187 | 0.26 | 0.95 | 1.71 | 100.00 | - | - | - | - | - |
| c8g.xlarge | direct | 3000 QPS, 30 s, /v1/messages | 2999 | 0.24 | 0.54 | 0.87 | 100.00 | - | - | - | - | - |
| c8g.xlarge | bifrost | max, 3 s, /v1/messages | 11015 | 2.47 | 4.89 | 10.26 | 100.00 | 234 | 401 | 578 | 678 | - |
| c8g.xlarge | bifrost | 3000 QPS, 30 s, /v1/messages | 2999 | 1.93 | 2.73 | 5.07 | 100.00 | 102 | 121 | 565 | 626 | - |
| c8g.xlarge | litellm | max, 3 s, /v1/messages | 3884 | 7.97 | 11.85 | 15.70 | 100.00 | 184 | 253 | 5520 | 5521 | - |
| c8g.xlarge | litellm | 3000 QPS, 30 s, /v1/messages | 2999 | 4.01 | 6.14 | 6.99 | 100.00 | 179 | 188 | 5524 | 5524 | - |
| c8g.xlarge | agentgateway | max, 3 s, /v1/messages | 34413 | 0.91 | 1.17 | 1.55 | 100.00 | 215 | 367 | 20 | 21 | - |
| c8g.xlarge | agentgateway | 3000 QPS, 30 s, /v1/messages | 2999 | 0.84 | 1.00 | 1.32 | 100.00 | 29 | 32 | 18 | 19 | - |

## Anthropic Messages API (/v1/messages, 60 ms mock, 1 KB, fixed rate)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | agentgateway | 500 | 500 | 100.00 | 60.84 | 61.67 | +0.62 | +0.50 | 14 | 16 | 20 | 0.105 | - |
| c7g.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.93 | 61.70 | +0.41 | +0.57 | 55 | 56 | 60 | 0.026 | - |
| c7g.xlarge | agentgateway | 5000 | 5000 | 100.00 | 60.83 | 63.12 | +0.40 | +1.75 | 135 | 137 | 151 | 0.010 | - |
| c7g.xlarge | bifrost | 500 | 500 | 100.00 | 61.19 | 61.98 | +0.96 | +0.81 | 38 | 47 | 605 | 0.105 | - |
| c7g.xlarge | bifrost | 2000 | 2000 | 100.00 | 61.11 | 62.86 | +0.59 | +1.73 | 144 | 155 | 747 | 0.026 | - |
| c7g.xlarge | bifrost | 5000 | 5000 | 100.00 | 61.60 | 118.19 | +1.17 | +56.82 | 311 | 336 | 1807 | 0.010 | - |
| c7g.xlarge | litellm | 500 | 500 | 100.00 | 61.56 | 62.34 | +1.34 | +1.18 | 52 | 53 | 5528 | 0.105 | - |
| c7g.xlarge | litellm | 2000 | 2000 | 100.00 | 62.09 | 65.03 | +1.56 | +3.90 | 207 | 209 | 5585 | 0.026 | - |
| c7g.xlarge | litellm | 5000 | 0 | 0.00 | 0.00 | 0.00 | n/a | n/a | 99 | 101 | 2327 | n/a | crashed: out of memory |
| c7i.xlarge | litellm | 500 | 500 | 100.00 | 61.64 | 62.64 | +1.42 | +1.48 | 43 | 46 | 5484 | 0.129 | - |
| c7i.xlarge | litellm | 2000 | 2000 | 100.00 | 61.79 | 65.81 | +1.31 | +4.76 | 201 | 213 | 5545 | 0.032 | - |
| c7i.xlarge | litellm | 5000 | 0 | 0.00 | 0.00 | 0.00 | n/a | n/a | 99 | 100 | 2333 | n/a | crashed: out of memory |
| c7i.xlarge | agentgateway | 500 | 500 | 100.00 | 61.07 | 62.06 | +0.85 | +0.90 | 13 | 13 | 24 | 0.129 | - |
| c7i.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.97 | 61.70 | +0.49 | +0.65 | 37 | 39 | 52 | 0.032 | - |
| c7i.xlarge | agentgateway | 5000 | 5000 | 100.00 | 60.87 | 62.22 | +0.46 | +1.04 | 84 | 92 | 166 | 0.013 | - |
| c7i.xlarge | bifrost | 500 | 500 | 100.00 | 61.29 | 62.25 | +1.06 | +1.09 | 38 | 49 | 580 | 0.129 | - |
| c7i.xlarge | bifrost | 2000 | 2000 | 100.00 | 61.08 | 62.40 | +0.60 | +1.35 | 137 | 143 | 735 | 0.032 | - |
| c7i.xlarge | bifrost | 5000 | 5000 | 100.00 | 61.67 | 144.33 | +1.27 | +83.15 | 321 | 340 | 1481 | 0.013 | - |
| c8g.xlarge | bifrost | 500 | 500 | 100.00 | 60.96 | 61.77 | +0.73 | +0.60 | 26 | 32 | 571 | 0.115 | - |
| c8g.xlarge | bifrost | 2000 | 2000 | 100.00 | 60.96 | 61.86 | +0.46 | +0.74 | 98 | 100 | 726 | 0.029 | - |
| c8g.xlarge | bifrost | 5000 | 5000 | 100.00 | 61.01 | 70.67 | +0.62 | +9.46 | 224 | 237 | 1203 | 0.012 | - |
| c8g.xlarge | litellm | 500 | 500 | 100.00 | 61.32 | 62.05 | +1.09 | +0.88 | 35 | 36 | 5526 | 0.115 | - |
| c8g.xlarge | litellm | 2000 | 2000 | 100.00 | 61.39 | 62.43 | +0.89 | +1.30 | 140 | 142 | 5586 | 0.029 | - |
| c8g.xlarge | litellm | 5000 | 0 | 0.00 | 0.00 | 0.00 | n/a | n/a | 99 | 101 | 2336 | n/a | crashed: out of memory |
| c8g.xlarge | agentgateway | 500 | 500 | 100.00 | 60.74 | 61.55 | +0.50 | +0.38 | 8 | 8 | 20 | 0.115 | - |
| c8g.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.96 | 61.59 | +0.46 | +0.46 | 31 | 32 | 56 | 0.029 | - |
| c8g.xlarge | agentgateway | 5000 | 5000 | 100.00 | 60.82 | 62.69 | +0.42 | +1.49 | 75 | 77 | 163 | 0.012 | - |

## Realistic on the Anthropic Messages API (/v1/messages) (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)

The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over.

| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | direct | 200 | 198 | 99.06 | 56 | 57 | 0 | 544.7 | 991.9 | 2708.2 | 4900.5 | 579 | - | - | - | - |
| c7g.xlarge | direct | 500 | 495 | 98.95 | 162 | 152 | 0 | 548.8 | 991.4 | 2722.9 | 4900.3 | 1405 | - | - | - | - |
| c7g.xlarge | direct | 1000 | 990 | 99.00 | 285 | 317 | 0 | 549.2 | 991.8 | 2723.3 | 4900.3 | 2791 | - | - | - | - |
| c7g.xlarge | direct | 2000 | 1979 | 98.97 | 611 | 622 | 0 | 550.5 | 991.8 | 2729.3 | 4899.7 | 5516 | - | - | - | - |
| c7g.xlarge | agentgateway | 200 | 198 | 98.98 | 65 | 57 | 0 | 550.2 | 993.4 | 2727.4 | 4906.6 | 584 | 37 | 40 | 76 | - |
| c7g.xlarge | agentgateway | 500 | 495 | 99.03 | 158 | 132 | 0 | 554.2 | 992.0 | 2745.1 | 4899.9 | 1410 | 87 | 91 | 168 | - |
| c7g.xlarge | agentgateway | 1000 | 990 | 99.02 | 299 | 292 | 0 | 553.2 | 992.2 | 2747.4 | 4908.2 | 2777 | 174 | 180 | 317 | - |
| c7g.xlarge | agentgateway | 2000 | 1979 | 98.95 | 610 | 653 | 0 | 551.4 | 993.0 | 2720.5 | 4893.8 | 5498 | 332 | 342 | 594 | - |
| c7g.xlarge | bifrost | 200 | 198 | 99.04 | 47 | 68 | 0 | 539.8 | 993.0 | 2671.9 | 4901.8 | 574 | 104 | 118 | 768 | - |
| c7g.xlarge | bifrost | 500 | 495 | 98.96 | 155 | 157 | 0 | 557.9 | 1001.1 | 2730.8 | 4911.8 | 1413 | 241 | 259 | 1315 | - |
| c7g.xlarge | bifrost | 1000 | 991 | 99.08 | 253 | 301 | 0 | 896.8 | 1689.2 | 3037.0 | 5361.8 | 3215 | 394 | 408 | 2190 | - |
| c7g.xlarge | bifrost | 2000 | 378 | 18.91 | 114 | 140 | 97050 | 14612.0 | 36023.6 | 16752.6 | 37661.8 | 30000 | 389 | 410 | 6093 | crashed: out of memory |
| c7g.xlarge | litellm | 200 | 200 | 100.00 | 0 | 0 | 0 | 558.4 | 1697.7 | 2759.5 | 4916.7 | 586 | 60 | 64 | 5625 | - |
| c7g.xlarge | litellm | 500 | 500 | 100.00 | 0 | 0 | 0 | 555.2 | 1001.3 | 2749.5 | 4916.5 | 1422 | 145 | 152 | 5748 | - |
| c7g.xlarge | litellm | 1000 | 1000 | 100.00 | 0 | 0 | 0 | 564.0 | 1046.0 | 2762.8 | 4926.4 | 2865 | 282 | 296 | 5980 | - |
| c7g.xlarge | litellm | 2000 | 0 | 0.00 | 0 | 0 | 120000 | 0.0 | 0.0 | 0.0 | 0.0 | 10459 | 99 | 101 | 2343 | crashed: out of memory |
| c7i.xlarge | direct | 200 | 198 | 98.86 | 69 | 68 | 0 | 551.9 | 991.4 | 2730.3 | 4898.6 | 579 | - | - | - | - |
| c7i.xlarge | direct | 500 | 495 | 99.05 | 138 | 148 | 0 | 549.3 | 991.6 | 2724.9 | 4901.2 | 1410 | - | - | - | - |
| c7i.xlarge | direct | 1000 | 990 | 99.03 | 273 | 306 | 0 | 551.0 | 991.6 | 2732.1 | 4899.7 | 2790 | - | - | - | - |
| c7i.xlarge | direct | 2000 | 1980 | 99.02 | 603 | 579 | 0 | 550.0 | 991.6 | 2726.7 | 4898.4 | 5535 | - | - | - | - |
| c7i.xlarge | litellm | 200 | 200 | 100.00 | 0 | 0 | 0 | 555.9 | 1624.5 | 2749.0 | 4920.7 | 588 | 51 | 54 | 5563 | - |
| c7i.xlarge | litellm | 500 | 500 | 100.00 | 0 | 0 | 0 | 554.4 | 1598.5 | 2739.3 | 4916.7 | 1431 | 130 | 137 | 5696 | - |
| c7i.xlarge | litellm | 1000 | 1000 | 100.00 | 0 | 0 | 0 | 559.3 | 1002.2 | 2759.1 | 4915.4 | 2823 | 270 | 293 | 5918 | - |
| c7i.xlarge | litellm | 2000 | 0 | 0.00 | 0 | 0 | 120000 | 0.0 | 0.0 | 0.0 | 0.0 | 11377 | 99 | 100 | 2324 | crashed: out of memory |
| c7i.xlarge | agentgateway | 200 | 198 | 98.87 | 66 | 70 | 0 | 559.1 | 992.2 | 2765.7 | 4907.2 | 581 | 25 | 29 | 93 | - |
| c7i.xlarge | agentgateway | 500 | 495 | 99.07 | 142 | 138 | 0 | 552.5 | 992.5 | 2736.1 | 4902.9 | 1416 | 60 | 67 | 172 | - |
| c7i.xlarge | agentgateway | 1000 | 990 | 98.98 | 314 | 296 | 0 | 549.2 | 991.8 | 2712.0 | 4899.0 | 2806 | 122 | 134 | 326 | - |
| c7i.xlarge | agentgateway | 2000 | 1981 | 99.06 | 555 | 571 | 0 | 552.5 | 992.2 | 2727.8 | 4891.0 | 5523 | 258 | 296 | 622 | - |
| c7i.xlarge | bifrost | 200 | 198 | 99.02 | 60 | 58 | 0 | 558.6 | 991.6 | 2766.9 | 4897.0 | 582 | 90 | 116 | 776 | - |
| c7i.xlarge | bifrost | 500 | 495 | 98.98 | 158 | 149 | 0 | 563.5 | 1006.1 | 2741.7 | 4914.0 | 1422 | 224 | 253 | 1244 | - |
| c7i.xlarge | bifrost | 1000 | 990 | 99.03 | 297 | 282 | 0 | 1056.7 | 1918.7 | 3164.1 | 5577.0 | 3364 | 396 | 407 | 2256 | - |
| c7i.xlarge | bifrost | 2000 | 495 | 24.74 | 161 | 188 | 89963 | 13388.2 | 58008.1 | 17569.5 | 58692.8 | 30000 | 391 | 410 | 5771 | crashed: out of memory |
| c8g.xlarge | direct | 200 | 198 | 98.96 | 57 | 68 | 0 | 555.1 | 991.1 | 2750.3 | 4898.0 | 580 | - | - | - | - |
| c8g.xlarge | direct | 500 | 495 | 99.05 | 139 | 145 | 0 | 548.3 | 991.3 | 2719.9 | 4899.0 | 1421 | - | - | - | - |
| c8g.xlarge | direct | 1000 | 989 | 98.92 | 310 | 340 | 0 | 554.1 | 991.1 | 2747.3 | 4897.2 | 2798 | - | - | - | - |
| c8g.xlarge | direct | 2000 | 1981 | 99.03 | 556 | 610 | 0 | 550.2 | 991.7 | 2728.3 | 4898.6 | 5540 | - | - | - | - |
| c8g.xlarge | bifrost | 200 | 198 | 98.92 | 67 | 63 | 0 | 550.4 | 991.1 | 2727.2 | 4895.2 | 592 | 71 | 82 | 776 | - |
| c8g.xlarge | bifrost | 500 | 495 | 99.04 | 137 | 152 | 0 | 554.4 | 994.3 | 2739.9 | 4905.1 | 1409 | 174 | 188 | 1241 | - |
| c8g.xlarge | bifrost | 1000 | 990 | 99.03 | 283 | 298 | 0 | 606.2 | 1168.4 | 2771.7 | 4947.8 | 2881 | 335 | 352 | 2149 | - |
| c8g.xlarge | bifrost | 2000 | 414 | 20.71 | 137 | 128 | 94883 | 6483.4 | 22238.6 | 8854.5 | 23581.5 | 30000 | 387 | 411 | 6005 | crashed: out of memory |
| c8g.xlarge | litellm | 200 | 200 | 100.00 | 0 | 0 | 0 | 554.5 | 1000.2 | 2743.5 | 4915.8 | 588 | 44 | 46 | 5615 | - |
| c8g.xlarge | litellm | 500 | 500 | 100.00 | 0 | 0 | 0 | 561.0 | 1190.4 | 2768.3 | 4917.1 | 1443 | 103 | 107 | 5750 | - |
| c8g.xlarge | litellm | 1000 | 1000 | 100.00 | 0 | 0 | 0 | 555.3 | 1001.4 | 2751.2 | 4917.2 | 2817 | 210 | 213 | 5969 | - |
| c8g.xlarge | litellm | 2000 | 0 | 0.00 | 0 | 0 | 120000 | 0.0 | 0.0 | 0.0 | 0.0 | 11575 | 99 | 100 | 2346 | crashed: out of memory |
| c8g.xlarge | agentgateway | 200 | 198 | 99.02 | 52 | 66 | 0 | 551.8 | 992.9 | 2738.2 | 4906.5 | 574 | 23 | 25 | 76 | - |
| c8g.xlarge | agentgateway | 500 | 495 | 99.01 | 141 | 155 | 0 | 554.0 | 991.4 | 2743.3 | 4897.2 | 1413 | 57 | 60 | 168 | - |
| c8g.xlarge | agentgateway | 1000 | 990 | 99.00 | 302 | 301 | 0 | 551.8 | 991.8 | 2732.0 | 4897.5 | 2794 | 118 | 122 | 316 | - |
| c8g.xlarge | agentgateway | 2000 | 1982 | 99.09 | 556 | 541 | 0 | 550.8 | 992.2 | 2718.2 | 4890.3 | 5496 | 242 | 250 | 603 | - |

## Which LiteLLM code path served each scenario

Checked per run with a probe request: an x-litellm-rust: true response header means Rust answered (LiteLLM's Rust front door, LITELLM_RUST_FIRST, >= 1.112.0).
No header is not proof of pure Python: from 1.111, /v1/messages to an Anthropic model always makes the model call in LiteLLM's in-process Rust core, which does not set the header on Messages responses. OpenAI-format routes are Python.

| Host | Scenario | Load | Path |
|---|---|---|---|
| c7g.xlarge | linanthropic | max | mixed |
| c7g.xlarge | linanthropic | 3000 | mixed |
| c7g.xlarge | anthropic | 500 | mixed |
| c7g.xlarge | anthropic | 2000 | mixed |
| c7g.xlarge | anthropic | 5000 | python-server |
| c7g.xlarge | realisticanthropic | 200 | mixed |
| c7g.xlarge | realisticanthropic | 500 | mixed |
| c7g.xlarge | realisticanthropic | 1000 | mixed |
| c7g.xlarge | realisticanthropic | 2000 | python-server |
| c7i.xlarge | linanthropic | max | mixed |
| c7i.xlarge | linanthropic | 3000 | mixed |
| c7i.xlarge | anthropic | 500 | mixed |
| c7i.xlarge | anthropic | 2000 | mixed |
| c7i.xlarge | anthropic | 5000 | python-server |
| c7i.xlarge | realisticanthropic | 200 | mixed |
| c7i.xlarge | realisticanthropic | 500 | mixed |
| c7i.xlarge | realisticanthropic | 1000 | mixed |
| c7i.xlarge | realisticanthropic | 2000 | python-server |
| c8g.xlarge | linanthropic | max | mixed |
| c8g.xlarge | linanthropic | 3000 | mixed |
| c8g.xlarge | anthropic | 500 | mixed |
| c8g.xlarge | anthropic | 2000 | mixed |
| c8g.xlarge | anthropic | 5000 | python-server |
| c8g.xlarge | realisticanthropic | 200 | mixed |
| c8g.xlarge | realisticanthropic | 500 | mixed |
| c8g.xlarge | realisticanthropic | 1000 | mixed |
| c8g.xlarge | realisticanthropic | 2000 | python-server |

## Repeatability (headline tests run 3 times)

Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets.

| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |
|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | direct | linanthropic | max | 3 | 82633 (82233-83425) | 0.26 (0.26-0.26) | 1.70 (1.66-1.73) | 100.00 (100.00-100.00) |
| c7g.xlarge | direct | linanthropic | 3000 | 3 | 2999 (2999-2999) | 0.23 (0.23-0.23) | 0.86 (0.86-0.87) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentgateway | linanthropic | max | 3 | 19972 (19747-20231) | 1.60 (1.58-1.62) | 2.56 (2.50-2.68) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentgateway | linanthropic | 3000 | 3 | 2999 (2999-2999) | 1.46 (1.46-1.47) | 1.95 (1.95-1.96) | 100.00 (100.00-100.00) |
| c7g.xlarge | bifrost | linanthropic | max | 3 | 7061 (6982-7108) | 3.95 (3.94-3.96) | 15.05 (14.61-15.37) | 100.00 (100.00-100.00) |
| c7g.xlarge | bifrost | linanthropic | 3000 | 3 | 2999 (2999-2999) | 3.15 (3.15-3.16) | 7.47 (7.42-7.55) | 100.00 (100.00-100.00) |
| c7g.xlarge | litellm | linanthropic | max | 3 | 2663 (2649-2681) | 11.69 (11.58-11.76) | 23.55 (23.42-23.73) | 100.00 (100.00-100.00) |
| c7g.xlarge | litellm | linanthropic | 3000 | 3 | 2670 (2652-2690) | 11.68 (11.61-11.76) | 23.30 (23.06-23.44) | 100.00 (100.00-100.00) |
| c7g.xlarge | direct | realisticanthropic | 2000 | 3 | 1980 (1979-1981) | 2730.00 (2716.76-2743.99) | 4898.61 (4896.77-4899.71) | 99.00 (98.97-99.04) |
| c7g.xlarge | agentgateway | realisticanthropic | 2000 | 3 | 1980 (1979-1980) | 2720.62 (2720.48-2720.83) | 4894.40 (4893.76-4894.77) | 98.97 (98.95-98.98) |
| c7g.xlarge | bifrost | realisticanthropic | 2000 | 3 | 491 (378-595) | 26766.95 (16752.62-33413.33) | 51996.79 (37661.78-59215.13) | 24.54 (18.91-29.74) |
| c7g.xlarge | litellm | realisticanthropic | 2000 | 3 | 0 (0-0) | 0.00 (0.00-0.00) | 0.00 (0.00-0.00) | 0.00 (0.00-0.00) |
| c7i.xlarge | direct | linanthropic | max | 3 | 83746 (83374-84376) | 0.25 (0.25-0.25) | 1.68 (1.65-1.73) | 100.00 (100.00-100.00) |
| c7i.xlarge | direct | linanthropic | 3000 | 3 | 2999 (2999-2999) | 0.22 (0.22-0.23) | 0.84 (0.83-0.85) | 100.00 (100.00-100.00) |
| c7i.xlarge | litellm | linanthropic | max | 3 | 2941 (2933-2952) | 10.74 (10.71-10.79) | 18.90 (18.49-19.17) | 100.00 (100.00-100.00) |
| c7i.xlarge | litellm | linanthropic | 3000 | 3 | 2920 (2910-2938) | 10.56 (10.44-10.74) | 18.91 (18.79-19.01) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentgateway | linanthropic | max | 3 | 28767 (28681-28909) | 1.10 (1.10-1.10) | 1.80 (1.78-1.81) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentgateway | linanthropic | 3000 | 3 | 2999 (2999-2999) | 1.27 (1.27-1.28) | 1.69 (1.68-1.70) | 100.00 (100.00-100.00) |
| c7i.xlarge | bifrost | linanthropic | max | 3 | 6593 (6538-6624) | 4.11 (4.10-4.11) | 16.94 (16.73-17.20) | 100.00 (100.00-100.00) |
| c7i.xlarge | bifrost | linanthropic | 3000 | 3 | 2999 (2999-2999) | 3.14 (3.13-3.14) | 7.92 (7.87-7.95) | 100.00 (100.00-100.00) |
| c7i.xlarge | direct | realisticanthropic | 2000 | 3 | 1980 (1980-1981) | 2729.33 (2726.71-2731.04) | 4897.44 (4896.80-4898.35) | 99.02 (98.99-99.05) |
| c7i.xlarge | litellm | realisticanthropic | 2000 | 3 | 0 (0-0) | 0.00 (0.00-0.00) | 0.00 (0.00-0.00) | 0.00 (0.00-0.00) |
| c7i.xlarge | agentgateway | realisticanthropic | 2000 | 3 | 1981 (1980-1981) | 2724.90 (2720.82-2727.79) | 4890.81 (4890.50-4891.02) | 99.03 (99.01-99.06) |
| c7i.xlarge | bifrost | realisticanthropic | 2000 | 3 | 441 (410-495) | 15886.46 (13632.65-17569.51) | 50968.78 (44716.66-58692.78) | 22.05 (20.48-24.74) |
| c8g.xlarge | direct | linanthropic | max | 3 | 81843 (81568-82187) | 0.26 (0.26-0.27) | 1.71 (1.71-1.71) | 100.00 (100.00-100.00) |
| c8g.xlarge | direct | linanthropic | 3000 | 3 | 2999 (2999-2999) | 0.24 (0.24-0.24) | 0.88 (0.87-0.88) | 100.00 (100.00-100.00) |
| c8g.xlarge | bifrost | linanthropic | max | 3 | 10910 (10834-11015) | 2.50 (2.47-2.52) | 9.95 (9.70-10.26) | 100.00 (100.00-100.00) |
| c8g.xlarge | bifrost | linanthropic | 3000 | 3 | 2999 (2999-2999) | 1.95 (1.93-2.00) | 5.27 (5.07-5.66) | 100.00 (100.00-100.00) |
| c8g.xlarge | litellm | linanthropic | max | 3 | 3875 (3865-3884) | 7.98 (7.95-8.03) | 15.83 (15.70-15.98) | 100.00 (100.00-100.00) |
| c8g.xlarge | litellm | linanthropic | 3000 | 3 | 2999 (2999-2999) | 4.00 (3.96-4.02) | 7.01 (6.98-7.06) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentgateway | linanthropic | max | 3 | 34520 (34413-34631) | 0.91 (0.91-0.91) | 1.55 (1.54-1.56) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentgateway | linanthropic | 3000 | 3 | 2999 (2999-2999) | 0.85 (0.84-0.86) | 1.32 (1.32-1.32) | 100.00 (100.00-100.00) |
| c8g.xlarge | direct | realisticanthropic | 2000 | 3 | 1980 (1979-1981) | 2728.91 (2725.74-2732.74) | 4899.60 (4898.64-4900.22) | 98.98 (98.95-99.03) |
| c8g.xlarge | bifrost | realisticanthropic | 2000 | 3 | 478 (323-696) | 8973.52 (8134.78-9931.28) | 26231.21 (19036.30-36075.86) | 23.88 (16.13-34.81) |
| c8g.xlarge | litellm | realisticanthropic | 2000 | 3 | 0 (0-0) | 0.00 (0.00-0.00) | 0.00 (0.00-0.00) | 0.00 (0.00-0.00) |
| c8g.xlarge | agentgateway | realisticanthropic | 2000 | 3 | 1981 (1980-1982) | 2724.09 (2718.21-2728.00) | 4890.95 (4890.29-4891.73) | 99.04 (98.99-99.09) |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c7g.xlarge | 45 | 11 / 163 | 0 | litellm anthropic 5000 r1 (oom), bifrost realisticanthropic 2000 r1 (oom), litellm realisticanthropic 2000 r1 (oom), litellm realisticanthropic 2000 r2 (oom), litellm realisticanthropic 2000 r3 (oom) |
| c7i.xlarge | 45 | 7 / 118 | 0 | litellm anthropic 5000 r1 (oom), litellm realisticanthropic 2000 r1 (oom), litellm realisticanthropic 2000 r2 (oom), litellm realisticanthropic 2000 r3 (oom), bifrost realisticanthropic 2000 r1 (oom), bifrost realisticanthropic 2000 r2 (oom), bifrost realisticanthropic 2000 r3 (oom) |
| c8g.xlarge | 45 | 5 / 108 | 0 | litellm anthropic 5000 r1 (oom), bifrost realisticanthropic 2000 r1 (oom), bifrost realisticanthropic 2000 r2 (oom), bifrost realisticanthropic 2000 r3 (oom), litellm realisticanthropic 2000 r1 (oom), litellm realisticanthropic 2000 r2 (oom), litellm realisticanthropic 2000 r3 (oom) |

Mock LLM peak CPU across all runs: 766% of 1600% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
