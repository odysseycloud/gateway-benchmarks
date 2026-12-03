# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261202-001922

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.4xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Lin Sun's method (fortio, 32 connections, instant mock, 1 KB)

| Host | Gateway | Test | Throughput (req/s) | p50 ms | p90 ms | p99 ms | Success % | Avg CPU % | Peak CPU % | Avg mem MiB | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | direct | max, 3 s | 78187 | 0.27 | 1.00 | 1.81 | 100.00 | - | - | - | - | - |
| c7g.xlarge | direct | 3000 QPS, 30 s | 2999 | 0.29 | 0.58 | 0.93 | 100.00 | - | - | - | - | - |
| c7g.xlarge | agentgateway | max, 3 s | 19124 | 1.66 | 2.29 | 2.82 | 100.00 | 276 | 380 | 20 | 21 | - |
| c7g.xlarge | agentgateway | 3000 QPS, 30 s | 2999 | 1.41 | 1.71 | 1.91 | 100.00 | 56 | 62 | 18 | 19 | - |
| c7g.xlarge | bifrost | max, 3 s | 7344 | 3.76 | 7.61 | 15.36 | 100.00 | 230 | 398 | 605 | 733 | - |
| c7g.xlarge | bifrost | 3000 QPS, 30 s | 2999 | 2.99 | 4.23 | 7.93 | 100.00 | 166 | 181 | 618 | 678 | - |
| c7g.xlarge | agentrouter | max, 3 s | 5100 | 6.02 | 8.54 | 12.68 | 100.00 | 272 | 366 | 173 | 185 | config: tuned |
| c7g.xlarge | agentrouter | 3000 QPS, 30 s | 2999 | 4.97 | 5.95 | 9.73 | 100.00 | 177 | 194 | 178 | 215 | config: tuned |
| c7g.xlarge | litellm | max, 3 s | 360 | 100.25 | 175.62 | 192.58 | 100.00 | 245 | 382 | 4880 | 4886 | - |
| c7g.xlarge | litellm | 3000 QPS, 30 s | 346 | 101.02 | 180.31 | 198.15 | 100.00 | 355 | 387 | 4894 | 4895 | - |
| c7i.xlarge | direct | max, 3 s | 75706 | 0.28 | 1.04 | 1.87 | 100.00 | - | - | - | - | - |
| c7i.xlarge | direct | 3000 QPS, 30 s | 2999 | 0.31 | 0.59 | 0.95 | 100.00 | - | - | - | - | - |
| c7i.xlarge | agentrouter | max, 3 s | 5960 | 5.12 | 6.77 | 13.42 | 100.00 | 283 | 380 | 147 | 147 | config: tuned |
| c7i.xlarge | agentrouter | 3000 QPS, 30 s | 2999 | 3.97 | 4.49 | 9.78 | 100.00 | 145 | 167 | 147 | 148 | config: tuned |
| c7i.xlarge | litellm | max, 3 s | 337 | 87.00 | 181.52 | 199.93 | 100.00 | 317 | 398 | 4821 | 4821 | - |
| c7i.xlarge | litellm | 3000 QPS, 30 s | 328 | 100.37 | 180.58 | 198.63 | 100.00 | 363 | 392 | 4821 | 4822 | - |
| c7i.xlarge | agentgateway | max, 3 s | 30289 | 1.04 | 1.39 | 1.78 | 100.00 | 265 | 362 | 20 | 20 | - |
| c7i.xlarge | agentgateway | 3000 QPS, 30 s | 2999 | 1.10 | 1.33 | 1.50 | 100.00 | 38 | 39 | 18 | 18 | - |
| c7i.xlarge | bifrost | max, 3 s | 7770 | 3.47 | 7.21 | 15.06 | 100.00 | 227 | 407 | 600 | 685 | - |
| c7i.xlarge | bifrost | 3000 QPS, 30 s | 2999 | 2.56 | 3.47 | 6.84 | 100.00 | 135 | 154 | 560 | 596 | - |
| c8g.xlarge | direct | max, 3 s | 79339 | 0.26 | 0.99 | 1.79 | 100.00 | - | - | - | - | - |
| c8g.xlarge | direct | 3000 QPS, 30 s | 2999 | 0.29 | 0.56 | 0.89 | 100.00 | - | - | - | - | - |
| c8g.xlarge | bifrost | max, 3 s | 10692 | 2.54 | 4.91 | 10.62 | 100.00 | 229 | 395 | 678 | 757 | - |
| c8g.xlarge | bifrost | 3000 QPS, 30 s | 2999 | 2.13 | 2.93 | 5.83 | 100.00 | 114 | 128 | 590 | 652 | - |
| c8g.xlarge | agentrouter | max, 3 s | 7005 | 4.39 | 5.85 | 10.46 | 100.00 | 211 | 355 | 165 | 190 | config: tuned |
| c8g.xlarge | agentrouter | 3000 QPS, 30 s | 2999 | 3.82 | 4.44 | 6.98 | 100.00 | 133 | 147 | 177 | 182 | config: tuned |
| c8g.xlarge | litellm | max, 3 s | 449 | 97.78 | 139.91 | 148.92 | 100.00 | 289 | 373 | 4890 | 4890 | - |
| c8g.xlarge | litellm | 3000 QPS, 30 s | 429 | 19.52 | 255.17 | 286.84 | 100.00 | 346 | 381 | 4894 | 4896 | - |
| c8g.xlarge | agentgateway | max, 3 s | 32719 | 0.97 | 1.23 | 1.55 | 100.00 | 273 | 372 | 21 | 22 | - |
| c8g.xlarge | agentgateway | 3000 QPS, 30 s | 2999 | 0.90 | 1.08 | 1.36 | 100.00 | 33 | 36 | 18 | 18 | - |

## Overhead (fixed rate, 60 ms mock, 1 KB, non-streaming)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | agentgateway | 500 | 500 | 100.00 | 60.67 | 61.51 | +0.45 | +0.35 | 14 | 15 | 19 | 0.105 | - |
| c7g.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.89 | 61.51 | +0.40 | +0.40 | 56 | 58 | 55 | 0.026 | - |
| c7g.xlarge | agentgateway | 5000 | 5000 | 100.00 | 60.83 | 62.35 | +0.43 | +1.00 | 132 | 141 | 155 | 0.010 | - |
| c7g.xlarge | bifrost | 500 | 500 | 100.00 | 60.98 | 61.82 | +0.75 | +0.65 | 37 | 45 | 555 | 0.105 | - |
| c7g.xlarge | bifrost | 2000 | 2000 | 100.00 | 60.96 | 61.91 | +0.47 | +0.80 | 139 | 152 | 731 | 0.026 | - |
| c7g.xlarge | bifrost | 5000 | 5000 | 100.00 | 61.46 | 119.35 | +1.06 | +58.00 | 311 | 334 | 2085 | 0.010 | - |
| c7g.xlarge | agentrouter | 500 | 500 | 100.00 | 61.66 | 62.62 | +1.44 | +1.45 | 86 | 94 | 170 | 0.105 | config: tuned |
| c7g.xlarge | agentrouter | 2000 | 2000 | 100.00 | 62.33 | 67.37 | +1.83 | +6.26 | 265 | 273 | 221 | 0.026 | config: tuned |
| c7g.xlarge | agentrouter | 5000 | 5000 | 100.00 | 70.59 | 91.18 | +10.19 | +29.83 | 362 | 373 | 326 | 0.010 | config: tuned |
| c7g.xlarge | litellm | 500 | 442 | 88.32 | 10458.11 | 45505.40 | n/a | n/a | 373 | 396 | 5026 | n/a | - |
| c7g.xlarge | litellm | 2000 | 280 | 14.01 | 47523.53 | 59696.57 | n/a | n/a | 374 | 396 | 5036 | n/a | - |
| c7g.xlarge | litellm | 5000 | 262 | 5.24 | 51076.39 | 59734.54 | n/a | n/a | 375 | 394 | 5028 | n/a | - |
| c7i.xlarge | agentrouter | 500 | 500 | 100.00 | 61.51 | 62.43 | +1.27 | +1.25 | 66 | 76 | 140 | 0.129 | config: tuned |
| c7i.xlarge | agentrouter | 2000 | 2000 | 100.00 | 61.67 | 68.69 | +1.25 | +7.54 | 233 | 243 | 180 | 0.032 | config: tuned |
| c7i.xlarge | agentrouter | 5000 | 5000 | 100.00 | 65.89 | 82.82 | +5.56 | +21.58 | 357 | 368 | 258 | 0.013 | config: tuned |
| c7i.xlarge | litellm | 500 | 413 | 82.62 | 16000.79 | 41588.70 | n/a | n/a | 385 | 406 | 4948 | n/a | - |
| c7i.xlarge | litellm | 2000 | 249 | 12.46 | 52351.74 | 59676.18 | n/a | n/a | 386 | 411 | 4947 | n/a | - |
| c7i.xlarge | litellm | 5000 | 247 | 4.95 | 37336.82 | 59478.68 | n/a | n/a | 386 | 409 | 4940 | n/a | - |
| c7i.xlarge | agentgateway | 500 | 500 | 100.00 | 60.87 | 61.84 | +0.63 | +0.66 | 12 | 12 | 26 | 0.129 | - |
| c7i.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.78 | 61.51 | +0.35 | +0.37 | 38 | 39 | 54 | 0.032 | - |
| c7i.xlarge | agentgateway | 5000 | 5000 | 100.00 | 60.87 | 62.36 | +0.54 | +1.12 | 88 | 91 | 166 | 0.013 | - |
| c7i.xlarge | bifrost | 500 | 500 | 100.00 | 61.04 | 62.03 | +0.80 | +0.85 | 34 | 44 | 575 | 0.129 | - |
| c7i.xlarge | bifrost | 2000 | 2000 | 100.00 | 61.02 | 62.31 | +0.59 | +1.17 | 149 | 173 | 712 | 0.032 | - |
| c7i.xlarge | bifrost | 5000 | 5000 | 100.00 | 62.51 | 159.32 | +2.18 | +98.08 | 329 | 365 | 1367 | 0.013 | - |
| c8g.xlarge | bifrost | 500 | 500 | 100.00 | 60.95 | 61.78 | +0.73 | +0.62 | 27 | 33 | 576 | 0.115 | - |
| c8g.xlarge | bifrost | 2000 | 2000 | 100.00 | 61.01 | 61.99 | +0.49 | +0.88 | 98 | 109 | 735 | 0.029 | - |
| c8g.xlarge | bifrost | 5000 | 5000 | 100.00 | 61.05 | 72.36 | +0.63 | +11.07 | 225 | 238 | 1203 | 0.012 | - |
| c8g.xlarge | agentrouter | 500 | 500 | 100.00 | 61.48 | 62.29 | +1.25 | +1.13 | 62 | 68 | 168 | 0.115 | config: tuned |
| c8g.xlarge | agentrouter | 2000 | 2000 | 100.00 | 61.63 | 65.25 | +1.11 | +4.13 | 201 | 208 | 221 | 0.029 | config: tuned |
| c8g.xlarge | agentrouter | 5000 | 5000 | 100.00 | 63.60 | 73.95 | +3.18 | +12.67 | 319 | 326 | 321 | 0.012 | config: tuned |
| c8g.xlarge | litellm | 500 | 500 | 100.00 | 2870.75 | 29058.62 | +2810.52 | +28997.46 | 370 | 392 | 5099 | 0.115 | - |
| c8g.xlarge | litellm | 2000 | 589 | 29.44 | 49007.55 | 56090.08 | n/a | n/a | 370 | 396 | 5112 | n/a | - |
| c8g.xlarge | litellm | 5000 | 372 | 7.44 | 51464.00 | 56809.76 | n/a | n/a | 369 | 388 | 5086 | n/a | - |
| c8g.xlarge | agentgateway | 500 | 500 | 100.00 | 60.72 | 61.55 | +0.49 | +0.38 | 9 | 9 | 23 | 0.115 | - |
| c8g.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.97 | 61.59 | +0.45 | +0.48 | 35 | 36 | 46 | 0.029 | - |
| c8g.xlarge | agentgateway | 5000 | 5000 | 100.00 | 60.81 | 62.01 | +0.39 | +0.72 | 83 | 85 | 149 | 0.012 | - |

## Large prompts (64 KB requests, 60 ms mock, 1000 RPS)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | agentgateway | 1000 | 1000 | 100.00 | 61.37 | 62.40 | +0.45 | +0.64 | 46 | 48 | 62 | 0.052 | - |
| c7g.xlarge | bifrost | 1000 | 1000 | 100.00 | 62.15 | 64.11 | +1.23 | +2.35 | 173 | 178 | 735 | 0.052 | - |
| c7g.xlarge | agentrouter | 1000 | 1000 | 100.00 | 62.87 | 70.97 | +1.95 | +9.21 | 212 | 224 | 262 | 0.052 | config: tuned |
| c7g.xlarge | litellm | 1000 | 474 | 47.39 | 41955.46 | 59848.61 | n/a | n/a | 375 | 399 | 5035 | n/a | - |
| c7i.xlarge | agentrouter | 1000 | 1000 | 100.00 | 62.60 | 72.38 | +1.68 | +10.62 | 200 | 209 | 286 | 0.065 | config: tuned |
| c7i.xlarge | litellm | 1000 | 311 | 31.13 | 43984.46 | 59893.24 | n/a | n/a | 385 | 402 | 4932 | n/a | - |
| c7i.xlarge | agentgateway | 1000 | 1000 | 100.00 | 61.35 | 62.38 | +0.43 | +0.61 | 36 | 37 | 52 | 0.065 | - |
| c7i.xlarge | bifrost | 1000 | 1000 | 100.00 | 61.92 | 64.18 | +1.00 | +2.42 | 161 | 173 | 724 | 0.065 | - |
| c8g.xlarge | bifrost | 1000 | 1000 | 100.00 | 62.07 | 63.67 | +1.17 | +1.94 | 141 | 146 | 690 | 0.058 | - |
| c8g.xlarge | agentrouter | 1000 | 1000 | 100.00 | 62.40 | 68.72 | +1.50 | +6.98 | 163 | 170 | 248 | 0.058 | config: tuned |
| c8g.xlarge | litellm | 1000 | 658 | 65.79 | 30310.77 | 50769.28 | n/a | n/a | 369 | 392 | 5119 | n/a | - |

## Anthropic Messages API (/v1/messages, 60 ms mock, 1 KB, 2000 RPS)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.89 | 61.52 | +0.34 | +0.41 | 56 | 59 | 58 | 0.026 | - |
| c7g.xlarge | bifrost | 2000 | 2000 | 100.00 | 60.98 | 63.13 | +0.42 | +2.02 | 144 | 152 | 740 | 0.026 | - |
| c7g.xlarge | litellm | 2000 | 356 | 17.80 | 48500.86 | 59630.12 | n/a | n/a | 392 | 407 | 5111 | n/a | - |
| c7i.xlarge | litellm | 2000 | 172 | 8.60 | 49856.25 | 59804.83 | n/a | n/a | 393 | 416 | 4992 | n/a | - |
| c7i.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.76 | 61.51 | +0.40 | +0.37 | 35 | 36 | 50 | 0.032 | - |
| c7i.xlarge | bifrost | 2000 | 2000 | 100.00 | 60.95 | 62.69 | +0.59 | +1.55 | 127 | 133 | 758 | 0.032 | - |
| c8g.xlarge | bifrost | 2000 | 2000 | 100.00 | 60.97 | 62.53 | +0.42 | +1.41 | 101 | 111 | 740 | 0.029 | - |
| c8g.xlarge | litellm | 2000 | 610 | 30.52 | 42820.83 | 57306.10 | n/a | n/a | 393 | 408 | 5209 | n/a | - |
| c8g.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.95 | 61.57 | +0.40 | +0.46 | 32 | 33 | 49 | 0.029 | - |

## Realistic (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)

The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over.

| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | direct | 200 | 198 | 99.03 | 61 | 56 | 0 | 553.7 | 990.5 | 2740.2 | 4894.2 | 591 | - | - | - | - |
| c7g.xlarge | direct | 500 | 495 | 99.06 | 144 | 138 | 0 | 554.1 | 992.1 | 2746.5 | 4903.4 | 1408 | - | - | - | - |
| c7g.xlarge | direct | 1000 | 990 | 99.04 | 299 | 277 | 0 | 551.5 | 992.3 | 2735.2 | 4903.7 | 2790 | - | - | - | - |
| c7g.xlarge | direct | 2000 | 1980 | 99.01 | 590 | 597 | 0 | 549.3 | 991.5 | 2722.8 | 4897.9 | 5519 | - | - | - | - |
| c7g.xlarge | agentgateway | 200 | 198 | 99.09 | 59 | 50 | 0 | 553.3 | 991.1 | 2744.0 | 4896.5 | 584 | 35 | 37 | 77 | - |
| c7g.xlarge | agentgateway | 500 | 495 | 99.00 | 152 | 148 | 0 | 551.7 | 992.1 | 2732.9 | 4901.7 | 1403 | 89 | 94 | 167 | - |
| c7g.xlarge | agentgateway | 1000 | 990 | 99.02 | 295 | 296 | 0 | 553.8 | 992.5 | 2743.3 | 4902.6 | 2789 | 171 | 180 | 315 | - |
| c7g.xlarge | agentgateway | 2000 | 1980 | 99.01 | 589 | 599 | 0 | 549.5 | 993.1 | 2711.4 | 4894.1 | 5546 | 331 | 343 | 592 | - |
| c7g.xlarge | bifrost | 500 | 495 | 98.96 | 169 | 142 | 0 | 558.8 | 997.4 | 2751.6 | 4910.4 | 1414 | 235 | 254 | 1238 | - |
| c7g.xlarge | bifrost | 1000 | 990 | 98.97 | 317 | 303 | 0 | 734.7 | 1361.0 | 2863.2 | 5076.2 | 3020 | 393 | 402 | 2055 | - |
| c7g.xlarge | bifrost | 2000 | 158 | 7.89 | 61 | 76 | 110391 | 14912.9 | 24641.3 | 18101.7 | 26462.4 | 30000 | 390 | 404 | 6038 | crashed: out of memory |
| c7g.xlarge | agentrouter | 200 | 198 | 99.03 | 63 | 53 | 0 | 550.7 | 993.6 | 2724.3 | 4903.4 | 570 | 163 | 175 | 274 | config: tuned |
| c7g.xlarge | agentrouter | 500 | 373 | 74.59 | 114 | 7508 | 0 | 556.1 | 993.7 | 2744.7 | 4899.5 | 1037 | 263 | 274 | 406 | config: tuned |
| c7g.xlarge | agentrouter | 1000 | 373 | 37.31 | 118 | 37495 | 0 | 558.6 | 995.8 | 2754.6 | 4905.1 | 1068 | 289 | 297 | 405 | config: tuned |
| c7g.xlarge | agentrouter | 2000 | 373 | 18.67 | 112 | 97485 | 0 | 555.9 | 997.8 | 2730.8 | 4903.0 | 1141 | 321 | 330 | 406 | config: tuned |
| c7g.xlarge | litellm | 200 | 92 | 46.22 | 26 | 19 | 6409 | 28942.2 | 57994.9 | 52309.2 | 59683.7 | 9871 | 364 | 385 | 5783 | - |
| c7g.xlarge | litellm | 500 | 52 | 10.38 | 11 | 10 | 26864 | 44385.2 | 57835.0 | 52329.8 | 59852.0 | 28220 | 365 | 380 | 5706 | - |
| c7g.xlarge | litellm | 1000 | 62 | 6.18 | 16 | 14 | 56260 | 43775.7 | 57923.4 | 50267.5 | 59692.6 | 30000 | 365 | 381 | 5688 | - |
| c7g.xlarge | litellm | 2000 | 74 | 3.71 | 26 | 19 | 115509 | 42866.3 | 57409.2 | 52273.5 | 59782.3 | 30000 | 366 | 384 | 5680 | - |
| c7i.xlarge | direct | 200 | 198 | 99.02 | 58 | 60 | 0 | 553.2 | 992.5 | 2742.0 | 4908.9 | 573 | - | - | - | - |
| c7i.xlarge | direct | 500 | 495 | 98.98 | 149 | 156 | 0 | 555.4 | 990.9 | 2753.3 | 4897.7 | 1406 | - | - | - | - |
| c7i.xlarge | direct | 1000 | 990 | 98.96 | 325 | 300 | 0 | 549.6 | 991.7 | 2724.9 | 4899.9 | 2813 | - | - | - | - |
| c7i.xlarge | direct | 2000 | 1980 | 98.97 | 626 | 604 | 0 | 550.1 | 991.5 | 2726.3 | 4896.5 | 5510 | - | - | - | - |
| c7i.xlarge | agentrouter | 200 | 198 | 99.12 | 60 | 45 | 0 | 554.3 | 992.8 | 2739.5 | 4903.6 | 588 | 110 | 120 | 266 | config: tuned |
| c7i.xlarge | agentrouter | 500 | 372 | 74.48 | 101 | 7555 | 0 | 552.7 | 993.9 | 2733.4 | 4904.7 | 1039 | 192 | 203 | 375 | config: tuned |
| c7i.xlarge | agentrouter | 1000 | 376 | 37.58 | 129 | 37325 | 0 | 547.4 | 992.9 | 2705.9 | 4897.4 | 1091 | 243 | 252 | 380 | config: tuned |
| c7i.xlarge | agentrouter | 2000 | 374 | 18.69 | 115 | 97462 | 0 | 556.1 | 994.5 | 2743.4 | 4903.9 | 1166 | 295 | 306 | 384 | config: tuned |
| c7i.xlarge | litellm | 200 | 78 | 39.19 | 19 | 29 | 7249 | 30000.7 | 57261.2 | 51638.4 | 59923.6 | 9985 | 377 | 392 | 5660 | - |
| c7i.xlarge | litellm | 500 | 50 | 10.08 | 21 | 13 | 26941 | 44434.4 | 58288.7 | 52144.1 | 59852.4 | 28419 | 378 | 389 | 5594 | - |
| c7i.xlarge | litellm | 1000 | 61 | 6.06 | 23 | 19 | 56320 | 42692.3 | 56974.5 | 49555.5 | 59596.4 | 30000 | 379 | 394 | 5580 | - |
| c7i.xlarge | litellm | 2000 | 41 | 2.05 | 11 | 15 | 117513 | 45151.9 | 58082.1 | 51716.9 | 59891.7 | 30000 | 379 | 394 | 5493 | - |
| c7i.xlarge | agentgateway | 200 | 198 | 98.99 | 49 | 72 | 0 | 545.0 | 992.1 | 2702.4 | 4903.0 | 579 | 31 | 32 | 79 | - |
| c7i.xlarge | agentgateway | 500 | 495 | 98.95 | 176 | 140 | 0 | 550.1 | 991.8 | 2722.5 | 4899.6 | 1402 | 76 | 80 | 169 | - |
| c7i.xlarge | agentgateway | 1000 | 990 | 98.99 | 323 | 285 | 0 | 551.7 | 992.3 | 2730.9 | 4900.5 | 2772 | 153 | 157 | 317 | - |
| c7i.xlarge | agentgateway | 2000 | 1981 | 99.05 | 554 | 583 | 0 | 553.2 | 992.7 | 2730.4 | 4893.0 | 5568 | 300 | 312 | 615 | - |
| c7i.xlarge | bifrost | 200 | 198 | 98.99 | 68 | 53 | 0 | 551.9 | 991.4 | 2735.7 | 4896.8 | 576 | 94 | 109 | 732 | - |
| c7i.xlarge | bifrost | 500 | 495 | 99.07 | 138 | 141 | 0 | 556.3 | 998.6 | 2726.2 | 4909.3 | 1406 | 225 | 246 | 1205 | - |
| c7i.xlarge | bifrost | 1000 | 990 | 99.01 | 313 | 282 | 0 | 750.1 | 1453.4 | 2896.6 | 5119.8 | 3055 | 394 | 406 | 2013 | - |
| c7i.xlarge | bifrost | 2000 | 274 | 13.70 | 96 | 109 | 103354 | 11368.7 | 29659.8 | 14382.2 | 30711.3 | 30000 | 392 | 410 | 5789 | crashed: out of memory |
| c8g.xlarge | direct | 200 | 198 | 99.11 | 47 | 60 | 0 | 548.2 | 991.2 | 2720.1 | 4899.2 | 573 | - | - | - | - |
| c8g.xlarge | direct | 500 | 495 | 99.08 | 146 | 129 | 0 | 550.4 | 992.0 | 2728.4 | 4903.4 | 1418 | - | - | - | - |
| c8g.xlarge | direct | 1000 | 989 | 98.93 | 330 | 314 | 0 | 549.4 | 992.4 | 2724.4 | 4903.8 | 2773 | - | - | - | - |
| c8g.xlarge | direct | 2000 | 1980 | 98.97 | 622 | 608 | 0 | 548.3 | 991.6 | 2716.9 | 4898.1 | 5512 | - | - | - | - |
| c8g.xlarge | bifrost | 200 | 198 | 99.02 | 57 | 61 | 0 | 549.7 | 992.6 | 2724.8 | 4902.9 | 576 | 76 | 88 | 751 | - |
| c8g.xlarge | bifrost | 500 | 494 | 98.89 | 174 | 158 | 0 | 548.5 | 992.4 | 2707.1 | 4908.4 | 1415 | 177 | 192 | 1188 | - |
| c8g.xlarge | bifrost | 1000 | 990 | 98.98 | 292 | 318 | 0 | 594.3 | 1128.8 | 2763.8 | 4935.5 | 2896 | 339 | 358 | 1906 | - |
| c8g.xlarge | bifrost | 2000 | 460 | 23.02 | 146 | 128 | 92100 | 6569.5 | 22376.9 | 9293.1 | 23526.6 | 30000 | 390 | 406 | 6017 | crashed: out of memory |
| c8g.xlarge | agentrouter | 200 | 198 | 99.03 | 67 | 49 | 0 | 548.7 | 992.8 | 2715.3 | 4901.3 | 570 | 123 | 132 | 319 | config: tuned |
| c8g.xlarge | agentrouter | 500 | 374 | 74.70 | 130 | 7460 | 0 | 554.8 | 993.2 | 2743.4 | 4902.2 | 1031 | 202 | 210 | 380 | config: tuned |
| c8g.xlarge | agentrouter | 1000 | 373 | 37.28 | 122 | 37511 | 0 | 554.6 | 994.8 | 2741.1 | 4906.9 | 1073 | 240 | 247 | 388 | config: tuned |
| c8g.xlarge | agentrouter | 2000 | 373 | 18.65 | 88 | 97532 | 0 | 554.4 | 992.8 | 2735.6 | 4892.2 | 1101 | 271 | 280 | 395 | config: tuned |
| c8g.xlarge | litellm | 500 | 76 | 15.13 | 29 | 23 | 25410 | 38661.0 | 57393.4 | 51298.9 | 59905.7 | 26663 | 362 | 386 | 5963 | - |
| c8g.xlarge | litellm | 1000 | 84 | 8.44 | 30 | 19 | 54886 | 39292.2 | 55570.7 | 49163.4 | 59065.7 | 30000 | 362 | 373 | 5950 | - |
| c8g.xlarge | litellm | 2000 | 84 | 4.20 | 21 | 20 | 114922 | 36148.6 | 55279.7 | 42874.3 | 58395.4 | 30000 | 362 | 374 | 5890 | - |
| c8g.xlarge | agentgateway | 200 | 198 | 98.92 | 53 | 76 | 0 | 543.2 | 990.9 | 2691.8 | 4899.5 | 583 | 27 | 28 | 77 | - |
| c8g.xlarge | agentgateway | 500 | 495 | 99.04 | 129 | 160 | 0 | 549.9 | 992.1 | 2720.9 | 4901.0 | 1408 | 66 | 70 | 168 | - |
| c8g.xlarge | agentgateway | 1000 | 990 | 99.00 | 291 | 311 | 0 | 552.7 | 992.1 | 2737.5 | 4901.1 | 2794 | 126 | 132 | 315 | - |
| c8g.xlarge | agentgateway | 2000 | 1981 | 99.06 | 539 | 584 | 0 | 550.1 | 992.6 | 2714.6 | 4891.7 | 5498 | 257 | 268 | 601 | - |

## Which LiteLLM code path served each scenario

Checked per run with a probe request: LiteLLM's Rust path adds an x-litellm-rust: true response header.

| Host | Scenario | Load | Path |
|---|---|---|---|
| c7g.xlarge | lin | max | python |
| c7g.xlarge | lin | 3000 | python |
| c7g.xlarge | overhead | 500 | python |
| c7g.xlarge | overhead | 2000 | python |
| c7g.xlarge | overhead | 5000 | python |
| c7g.xlarge | realistic | 200 | python |
| c7g.xlarge | realistic | 500 | python |
| c7g.xlarge | realistic | 1000 | python |
| c7g.xlarge | realistic | 2000 | python |
| c7g.xlarge | largeprompt | 1000 | python |
| c7g.xlarge | anthropic | 2000 | python |
| c7i.xlarge | lin | max | python |
| c7i.xlarge | lin | 3000 | python |
| c7i.xlarge | overhead | 500 | python |
| c7i.xlarge | overhead | 2000 | python |
| c7i.xlarge | overhead | 5000 | python |
| c7i.xlarge | realistic | 200 | python |
| c7i.xlarge | realistic | 500 | python |
| c7i.xlarge | realistic | 1000 | python |
| c7i.xlarge | realistic | 2000 | python |
| c7i.xlarge | largeprompt | 1000 | python |
| c7i.xlarge | anthropic | 2000 | python |
| c8g.xlarge | lin | max | python |
| c8g.xlarge | lin | 3000 | python |
| c8g.xlarge | overhead | 500 | python |
| c8g.xlarge | overhead | 2000 | python |
| c8g.xlarge | overhead | 5000 | python |
| c8g.xlarge | realistic | 500 | python |
| c8g.xlarge | realistic | 1000 | python |
| c8g.xlarge | realistic | 2000 | python |
| c8g.xlarge | largeprompt | 1000 | python |
| c8g.xlarge | anthropic | 2000 | python |

## Repeatability (headline tests run 3 times)

Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets.

| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |
|---|---|---|---|---|---|---|---|---|
| c7g.xlarge | direct | lin | max | 3 | 77578 (76973-78187) | 0.27 (0.27-0.27) | 1.85 (1.81-1.88) | 100.00 (100.00-100.00) |
| c7g.xlarge | direct | lin | 3000 | 3 | 2999 (2999-2999) | 0.29 (0.29-0.29) | 0.91 (0.89-0.93) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentgateway | lin | max | 3 | 18916 (18704-19124) | 1.68 (1.66-1.70) | 2.85 (2.82-2.87) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentgateway | lin | 3000 | 3 | 2999 (2999-2999) | 1.37 (1.34-1.41) | 1.84 (1.80-1.91) | 100.00 (100.00-100.00) |
| c7g.xlarge | bifrost | lin | max | 3 | 7233 (7135-7344) | 3.82 (3.76-3.87) | 15.31 (15.01-15.55) | 100.00 (100.00-100.00) |
| c7g.xlarge | bifrost | lin | 3000 | 3 | 2999 (2999-2999) | 3.02 (2.99-3.03) | 7.90 (7.82-7.94) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentrouter | lin | max | 3 | 5092 (5048-5129) | 6.05 (6.02-6.12) | 13.07 (12.68-13.43) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentrouter | lin | 3000 | 3 | 2999 (2999-2999) | 4.97 (4.86-5.08) | 9.40 (8.79-9.73) | 100.00 (100.00-100.00) |
| c7g.xlarge | litellm | lin | max | 3 | 356 (353-360) | 49.36 (23.79-100.25) | 278.07 (192.58-338.54) | 100.00 (100.00-100.00) |
| c7g.xlarge | litellm | lin | 3000 | 3 | 345 (344-346) | 75.28 (24.38-101.02) | 256.83 (198.15-374.11) | 100.00 (100.00-100.00) |
| c7g.xlarge | direct | overhead | 5000 | 3 | 5000 (5000-5000) | 60.40 (60.39-60.40) | 61.31 (61.21-61.38) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentgateway | overhead | 5000 | 3 | 5000 (5000-5000) | 60.83 (60.82-60.84) | 62.72 (62.35-63.03) | 100.00 (100.00-100.00) |
| c7g.xlarge | bifrost | overhead | 5000 | 3 | 5000 (5000-5000) | 61.42 (61.35-61.46) | 117.96 (114.15-120.39) | 100.00 (100.00-100.00) |
| c7g.xlarge | agentrouter | overhead | 5000 | 3 | 5000 (5000-5000) | 71.05 (70.59-71.60) | 91.43 (89.73-93.39) | 100.00 (100.00-100.00) |
| c7g.xlarge | litellm | overhead | 5000 | 3 | 241 (216-262) | 42617.99 (36536.64-51076.39) | 59641.08 (59556.64-59734.54) | 4.81 (4.33-5.24) |
| c7g.xlarge | direct | realistic | 2000 | 3 | 1980 (1980-1981) | 2730.16 (2722.78-2737.84) | 4898.20 (4897.86-4898.78) | 99.02 (98.99-99.06) |
| c7g.xlarge | agentgateway | realistic | 2000 | 3 | 1981 (1980-1982) | 2717.97 (2711.42-2722.61) | 4894.78 (4894.06-4895.55) | 99.03 (99.01-99.08) |
| c7g.xlarge | bifrost | realistic | 2000 | 3 | 339 (151-707) | 21673.82 (18101.70-28816.56) | 37687.10 (26462.40-57395.17) | 16.94 (7.57-35.37) |
| c7g.xlarge | agentrouter | realistic | 2000 | 3 | 373 (371-374) | 2743.95 (2730.80-2768.51) | 4903.37 (4901.71-4905.40) | 18.64 (18.56-18.69) |
| c7g.xlarge | litellm | realistic | 2000 | 3 | 61 (52-74) | 53209.64 (52273.49-54141.27) | 59879.37 (59782.33-59936.10) | 3.03 (2.59-3.71) |
| c7i.xlarge | direct | lin | max | 3 | 75484 (75128-75706) | 0.28 (0.28-0.28) | 1.90 (1.87-1.95) | 100.00 (100.00-100.00) |
| c7i.xlarge | direct | lin | 3000 | 3 | 2999 (2999-2999) | 0.30 (0.29-0.31) | 0.96 (0.95-0.97) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentrouter | lin | max | 3 | 5947 (5869-6013) | 5.14 (5.09-5.22) | 12.91 (12.50-13.42) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentrouter | lin | 3000 | 3 | 2999 (2999-2999) | 4.04 (3.97-4.11) | 10.48 (9.78-11.17) | 100.00 (100.00-100.00) |
| c7i.xlarge | litellm | lin | max | 3 | 332 (329-337) | 92.19 (87.00-101.24) | 209.44 (199.93-221.47) | 100.00 (100.00-100.00) |
| c7i.xlarge | litellm | lin | 3000 | 3 | 329 (328-331) | 100.64 (100.37-100.87) | 198.53 (198.45-198.63) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentgateway | lin | max | 3 | 30276 (29887-30651) | 1.05 (1.03-1.06) | 1.78 (1.77-1.78) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentgateway | lin | 3000 | 3 | 2999 (2999-2999) | 1.10 (1.10-1.11) | 1.51 (1.50-1.52) | 100.00 (100.00-100.00) |
| c7i.xlarge | bifrost | lin | max | 3 | 7752 (7645-7842) | 3.48 (3.47-3.49) | 14.40 (13.93-15.06) | 100.00 (100.00-100.00) |
| c7i.xlarge | bifrost | lin | 3000 | 3 | 2999 (2999-2999) | 2.56 (2.55-2.56) | 6.74 (6.67-6.84) | 100.00 (100.00-100.00) |
| c7i.xlarge | direct | overhead | 5000 | 3 | 5000 (5000-5000) | 60.33 (60.33-60.33) | 61.29 (61.24-61.37) | 100.00 (100.00-100.00) |
| c7i.xlarge | agentrouter | overhead | 5000 | 3 | 5000 (5000-5000) | 65.74 (65.54-65.89) | 82.76 (81.59-83.89) | 100.00 (100.00-100.00) |
| c7i.xlarge | litellm | overhead | 5000 | 3 | 252 (247-255) | 42451.11 (37336.82-46598.69) | 59522.29 (59455.82-59632.36) | 5.05 (4.95-5.11) |
| c7i.xlarge | agentgateway | overhead | 5000 | 3 | 5000 (5000-5000) | 60.86 (60.85-60.87) | 62.25 (62.03-62.38) | 100.00 (100.00-100.00) |
| c7i.xlarge | bifrost | overhead | 5000 | 3 | 5000 (5000-5000) | 61.75 (61.32-62.51) | 143.34 (122.47-159.32) | 100.00 (100.00-100.00) |
| c7i.xlarge | direct | realistic | 2000 | 3 | 1980 (1980-1981) | 2725.86 (2724.12-2727.14) | 4897.99 (4896.53-4899.73) | 99.00 (98.97-99.04) |
| c7i.xlarge | agentrouter | realistic | 2000 | 3 | 374 (372-376) | 2729.07 (2704.63-2743.36) | 4899.74 (4897.45-4903.90) | 18.69 (18.58-18.81) |
| c7i.xlarge | litellm | realistic | 2000 | 3 | 41 (40-41) | 52207.96 (51716.85-52542.50) | 59902.00 (59882.41-59931.91) | 2.04 (2.00-2.06) |
| c7i.xlarge | agentgateway | realistic | 2000 | 3 | 1981 (1980-1981) | 2724.57 (2719.49-2730.39) | 4892.85 (4891.64-4893.94) | 99.02 (98.98-99.05) |
| c7i.xlarge | bifrost | realistic | 2000 | 3 | 506 (274-751) | 23845.66 (14382.17-34978.50) | 45869.63 (30711.33-59442.31) | 25.33 (13.70-37.57) |
| c8g.xlarge | direct | lin | max | 3 | 78351 (77833-79339) | 0.27 (0.26-0.27) | 1.83 (1.79-1.85) | 100.00 (100.00-100.00) |
| c8g.xlarge | direct | lin | 3000 | 3 | 2999 (2999-2999) | 0.28 (0.27-0.29) | 0.89 (0.89-0.89) | 100.00 (100.00-100.00) |
| c8g.xlarge | bifrost | lin | max | 3 | 10616 (10546-10692) | 2.57 (2.54-2.60) | 10.69 (10.62-10.84) | 100.00 (100.00-100.00) |
| c8g.xlarge | bifrost | lin | 3000 | 3 | 2999 (2999-2999) | 2.13 (2.11-2.16) | 5.81 (5.76-5.83) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentrouter | lin | max | 3 | 6980 (6957-7005) | 4.43 (4.39-4.47) | 9.96 (9.57-10.46) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentrouter | lin | 3000 | 3 | 2999 (2999-2999) | 3.76 (3.72-3.82) | 7.31 (6.98-7.60) | 100.00 (100.00-100.00) |
| c8g.xlarge | litellm | lin | max | 3 | 443 (433-449) | 98.73 (97.78-100.42) | 151.35 (148.92-153.94) | 100.00 (100.00-100.00) |
| c8g.xlarge | litellm | lin | 3000 | 3 | 442 (429-451) | 73.55 (19.52-100.61) | 218.48 (182.48-286.84) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentgateway | lin | max | 3 | 32648 (32262-32962) | 0.97 (0.96-0.98) | 1.56 (1.54-1.59) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentgateway | lin | 3000 | 3 | 2999 (2999-2999) | 0.91 (0.90-0.92) | 1.37 (1.36-1.38) | 100.00 (100.00-100.00) |
| c8g.xlarge | direct | overhead | 5000 | 3 | 5000 (5000-5000) | 60.42 (60.42-60.43) | 61.25 (61.20-61.28) | 100.00 (100.00-100.00) |
| c8g.xlarge | bifrost | overhead | 5000 | 3 | 5000 (5000-5000) | 61.05 (61.05-61.05) | 72.98 (72.13-74.44) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentrouter | overhead | 5000 | 3 | 5000 (5000-5000) | 63.81 (63.60-63.92) | 74.45 (73.95-74.79) | 100.00 (100.00-100.00) |
| c8g.xlarge | litellm | overhead | 5000 | 3 | 372 (366-379) | 54535.86 (51464.00-56279.30) | 58169.62 (56809.76-58879.84) | 7.44 (7.31-7.57) |
| c8g.xlarge | agentgateway | overhead | 5000 | 3 | 5000 (5000-5000) | 60.81 (60.81-60.81) | 62.03 (61.95-62.13) | 100.00 (100.00-100.00) |
| c8g.xlarge | direct | realistic | 2000 | 3 | 1980 (1979-1980) | 2729.01 (2716.89-2738.50) | 4899.31 (4898.06-4899.94) | 98.98 (98.97-99.00) |
| c8g.xlarge | bifrost | realistic | 2000 | 3 | 446 (399-480) | 10063.34 (8715.50-12181.45) | 24887.53 (21735.12-29400.89) | 22.33 (19.94-24.02) |
| c8g.xlarge | agentrouter | realistic | 2000 | 3 | 373 (372-374) | 2740.94 (2725.64-2761.56) | 4898.05 (4892.21-4901.03) | 18.64 (18.58-18.70) |
| c8g.xlarge | litellm | realistic | 2000 | 3 | 88 (81-99) | 47214.09 (42874.28-51810.89) | 58908.05 (58395.42-59862.38) | 4.40 (4.04-4.96) |
| c8g.xlarge | agentgateway | realistic | 2000 | 3 | 1980 (1980-1981) | 2713.85 (2709.53-2717.45) | 4891.92 (4891.74-4892.06) | 99.02 (98.99-99.06) |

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
| c8g.xlarge | arm64 | 0.2076 | litellm | 500 | 0.115 |

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c7g.xlarge | 74 | 5 / 48 | 11 | bifrost realistic 2000 r1 (oom), bifrost realistic 2000 r3 (oom) |
| c7i.xlarge | 75 | 5 / 25 | 10 | bifrost realistic 2000 r1 (oom), bifrost realistic 2000 r3 (oom) |
| c8g.xlarge | 73 | 6 / 106 | 6 | bifrost realistic 2000 r1 (oom), bifrost realistic 2000 r2 (oom), bifrost realistic 2000 r3 (oom) |

Mock LLM peak CPU across all runs: 752% of 1600% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
