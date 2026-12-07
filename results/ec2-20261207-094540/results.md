# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261207-094540

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.8xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Lin Sun's method (fortio, 32 connections, instant mock, 1 KB)

| Host | Gateway | Test | Throughput (req/s) | p50 ms | p90 ms | p99 ms | Success % | Avg CPU % | Peak CPU % | Avg mem MiB | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.2xlarge | direct | max, 3 s | 44431 | 0.36 | 1.88 | 3.89 | 100.00 | - | - | - | - | - |
| c8g.2xlarge | direct | 3000 QPS, 30 s | 2999 | 0.39 | 0.69 | 1.05 | 100.00 | - | - | - | - | - |
| c8g.2xlarge | agentgateway | max, 3 s | 38626 | 0.75 | 1.22 | 1.93 | 100.00 | 310 | 523 | 29 | 31 | - |
| c8g.2xlarge | agentgateway | 3000 QPS, 30 s | 2999 | 0.77 | 1.01 | 1.20 | 100.00 | 41 | 46 | 22 | 23 | - |
| c8g.2xlarge | bifrost | max, 3 s | 19793 | 1.35 | 2.53 | 5.83 | 100.00 | 456 | 780 | 689 | 794 | - |
| c8g.2xlarge | bifrost | 3000 QPS, 30 s | 2999 | 1.25 | 1.81 | 3.72 | 100.00 | 121 | 144 | 605 | 671 | - |
| c8g.2xlarge | agentrouter | max, 3 s | 11732 | 2.66 | 3.64 | 5.34 | 100.00 | 334 | 671 | 186 | 203 | config: tuned |
| c8g.2xlarge | agentrouter | 3000 QPS, 30 s | 2999 | 2.53 | 3.08 | 3.88 | 100.00 | 163 | 182 | 209 | 246 | config: tuned |
| c8g.2xlarge | litellm | max, 3 s | 693 | 24.89 | 118.12 | 136.10 | 100.00 | 409 | 762 | 9483 | 9502 | - |
| c8g.2xlarge | litellm | 3000 QPS, 30 s | 633 | 25.77 | 206.91 | 277.34 | 100.00 | 692 | 760 | 9506 | 9508 | - |
| c8g.4xlarge | direct | max, 3 s | 42780 | 0.38 | 1.97 | 3.97 | 100.00 | - | - | - | - | - |
| c8g.4xlarge | direct | 3000 QPS, 30 s | 2999 | 0.39 | 0.68 | 1.04 | 100.00 | - | - | - | - | - |
| c8g.4xlarge | bifrost | max, 3 s | 24488 | 0.88 | 1.98 | 8.46 | 100.00 | 548 | 1103 | 782 | 889 | - |
| c8g.4xlarge | bifrost | 3000 QPS, 30 s | 2999 | 1.05 | 1.37 | 2.80 | 100.00 | 149 | 168 | 676 | 725 | - |
| c8g.4xlarge | agentrouter | max, 3 s | 16466 | 1.86 | 2.48 | 3.66 | 100.00 | 591 | 1199 | 224 | 262 | config: tuned |
| c8g.4xlarge | agentrouter | 3000 QPS, 30 s | 2999 | 1.88 | 2.44 | 2.98 | 100.00 | 207 | 230 | 247 | 296 | config: tuned |
| c8g.4xlarge | litellm | max, 3 s | 1222 | 24.20 | 38.11 | 68.81 | 100.00 | 842 | 1550 | 18141 | 18229 | - |
| c8g.4xlarge | litellm | 3000 QPS, 30 s | 1249 | 25.20 | 29.43 | 36.97 | 100.00 | 1399 | 1591 | 18208 | 18225 | - |
| c8g.4xlarge | agentgateway | max, 3 s | 36188 | 0.76 | 1.43 | 2.44 | 100.00 | 279 | 585 | 37 | 42 | - |
| c8g.4xlarge | agentgateway | 3000 QPS, 30 s | 2999 | 0.78 | 1.02 | 1.21 | 100.00 | 44 | 49 | 30 | 31 | - |

## Overhead (fixed rate, 60 ms mock, 1 KB, non-streaming)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.2xlarge | agentgateway | 5000 | 5000 | 100.00 | 60.85 | 64.37 | +0.41 | -0.59 | 88 | 92 | 184 | 0.023 | - |
| c8g.2xlarge | agentgateway | 10000 | 10000 | 100.00 | 60.79 | 69.90 | +0.40 | +1.29 | 173 | 178 | 417 | 0.012 | - |
| c8g.2xlarge | agentgateway | 20000 | 20000 | 100.00 | 60.81 | 126.87 | +0.28 | +38.06 | 343 | 356 | 1372 | 0.006 | - |
| c8g.2xlarge | bifrost | 5000 | 5000 | 100.00 | 60.96 | 70.00 | +0.53 | +5.04 | 249 | 264 | 1202 | 0.023 | - |
| c8g.2xlarge | bifrost | 10000 | 10000 | 100.00 | 61.05 | 96.83 | +0.66 | +28.22 | 452 | 491 | 2365 | 0.012 | - |
| c8g.2xlarge | bifrost | 20000 | 15678 | 78.39 | 1843.24 | 2500.84 | n/a | n/a | 792 | 822 | 8404 | n/a | - |
| c8g.2xlarge | agentrouter | 5000 | 5000 | 100.00 | 61.61 | 65.91 | +1.18 | +0.96 | 446 | 463 | 325 | 0.023 | config: tuned |
| c8g.2xlarge | agentrouter | 10000 | 10000 | 100.00 | 63.60 | 73.85 | +3.21 | +5.24 | 629 | 644 | 442 | 0.012 | config: tuned |
| c8g.2xlarge | agentrouter | 20000 | 11830 | 59.15 | 82.14 | 120.86 | n/a | n/a | 752 | 766 | 963 | n/a | config: tuned |
| c8g.2xlarge | litellm | 5000 | 505 | 10.10 | 35759.40 | 57928.64 | n/a | n/a | 745 | 794 | 9804 | n/a | - |
| c8g.2xlarge | litellm | 10000 | 536 | 5.36 | 37104.70 | 59327.25 | n/a | n/a | 744 | 792 | 9814 | n/a | - |
| c8g.2xlarge | litellm | 20000 | 613 | 3.07 | 28832.17 | 58186.39 | n/a | n/a | 743 | 802 | 9838 | n/a | - |
| c8g.4xlarge | bifrost | 5000 | 5000 | 100.00 | 60.97 | 75.89 | +0.57 | +11.77 | 272 | 288 | 1214 | 0.046 | - |
| c8g.4xlarge | bifrost | 10000 | 10000 | 100.00 | 61.00 | 92.87 | +0.60 | +22.74 | 500 | 532 | 2174 | 0.023 | - |
| c8g.4xlarge | bifrost | 20000 | 20000 | 100.00 | 61.23 | 169.23 | +0.66 | +72.71 | 910 | 1009 | 5373 | 0.012 | - |
| c8g.4xlarge | agentrouter | 5000 | 5000 | 100.00 | 61.29 | 65.56 | +0.89 | +1.44 | 431 | 444 | 408 | 0.046 | config: tuned |
| c8g.4xlarge | agentrouter | 10000 | 10000 | 100.00 | 61.51 | 67.68 | +1.11 | -2.45 | 874 | 895 | 477 | 0.023 | config: tuned |
| c8g.4xlarge | agentrouter | 20000 | 15529 | 77.65 | 63.73 | 84.03 | n/a | n/a | 1226 | 1255 | 884 | n/a | config: tuned |
| c8g.4xlarge | litellm | 5000 | 1308 | 26.16 | 9677.93 | 57801.54 | n/a | n/a | 1541 | 1609 | 19121 | n/a | - |
| c8g.4xlarge | litellm | 10000 | 1282 | 12.82 | 6138.28 | 58855.10 | n/a | n/a | 1539 | 1609 | 19103 | n/a | - |
| c8g.4xlarge | litellm | 20000 | 1319 | 6.59 | 9124.05 | 58869.82 | n/a | n/a | 1542 | 1632 | 19074 | n/a | - |
| c8g.4xlarge | agentgateway | 5000 | 5000 | 100.00 | 60.85 | 64.71 | +0.45 | +0.59 | 86 | 88 | 218 | 0.046 | - |
| c8g.4xlarge | agentgateway | 10000 | 10000 | 100.00 | 60.76 | 67.66 | +0.35 | -2.47 | 173 | 176 | 473 | 0.023 | - |
| c8g.4xlarge | agentgateway | 20000 | 20000 | 100.00 | 60.80 | 117.37 | +0.24 | +20.84 | 342 | 409 | 1154 | 0.012 | - |

## Which LiteLLM code path served each scenario

Checked per run with a probe request: an x-litellm-rust: true response header means Rust answered (LiteLLM's Rust front door, LITELLM_RUST_FIRST, >= 1.112.0).
No header is not proof of pure Python: from 1.111, /v1/messages to an Anthropic model always makes the model call in LiteLLM's in-process Rust core, which does not set the header on Messages responses. OpenAI-format routes are Python.

| Host | Scenario | Load | Path |
|---|---|---|---|
| c8g.2xlarge | lin | max | python-server |
| c8g.2xlarge | lin | 3000 | python-server |
| c8g.2xlarge | overhead | 5000 | python-server |
| c8g.2xlarge | overhead | 10000 | python-server |
| c8g.2xlarge | overhead | 20000 | python-server |
| c8g.4xlarge | lin | max | python-server |
| c8g.4xlarge | lin | 3000 | python-server |
| c8g.4xlarge | overhead | 5000 | python-server |
| c8g.4xlarge | overhead | 10000 | python-server |
| c8g.4xlarge | overhead | 20000 | python-server |

## Repeatability (headline tests run 3 times)

Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets.

| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |
|---|---|---|---|---|---|---|---|---|
| c8g.2xlarge | direct | lin | max | 3 | 53312 (44431-69359) | 0.32 (0.22-0.37) | 3.51 (2.97-3.89) | 100.00 (100.00-100.00) |
| c8g.2xlarge | direct | lin | 3000 | 3 | 2999 (2999-2999) | 0.39 (0.39-0.39) | 1.05 (1.04-1.06) | 100.00 (100.00-100.00) |
| c8g.2xlarge | agentgateway | lin | max | 3 | 38304 (38105-38626) | 0.76 (0.75-0.77) | 1.96 (1.93-1.97) | 100.00 (100.00-100.00) |
| c8g.2xlarge | agentgateway | lin | 3000 | 3 | 2999 (2999-2999) | 0.77 (0.77-0.77) | 1.20 (1.19-1.23) | 100.00 (100.00-100.00) |
| c8g.2xlarge | bifrost | lin | max | 3 | 19511 (19137-19793) | 1.35 (1.35-1.35) | 6.83 (5.83-7.92) | 100.00 (100.00-100.00) |
| c8g.2xlarge | bifrost | lin | 3000 | 3 | 2999 (2999-2999) | 1.24 (1.23-1.25) | 3.70 (3.45-3.92) | 100.00 (100.00-100.00) |
| c8g.2xlarge | agentrouter | lin | max | 3 | 11611 (11516-11732) | 2.67 (2.66-2.68) | 5.54 (5.34-5.75) | 100.00 (100.00-100.00) |
| c8g.2xlarge | agentrouter | lin | 3000 | 3 | 2999 (2999-2999) | 2.47 (2.43-2.53) | 3.86 (3.82-3.88) | 100.00 (100.00-100.00) |
| c8g.2xlarge | litellm | lin | max | 3 | 675 (666-693) | 24.36 (23.61-24.89) | 179.86 (136.10-244.39) | 100.00 (100.00-100.00) |
| c8g.2xlarge | litellm | lin | 3000 | 3 | 649 (633-669) | 25.20 (23.90-25.92) | 233.47 (167.85-277.34) | 100.00 (100.00-100.00) |
| c8g.2xlarge | direct | overhead | 20000 | 3 | 20000 (20000-20000) | 60.54 (60.54-60.55) | 89.35 (88.81-89.79) | 100.00 (100.00-100.00) |
| c8g.2xlarge | agentgateway | overhead | 20000 | 3 | 20000 (20000-20000) | 60.81 (60.81-60.81) | 112.81 (105.23-126.87) | 100.00 (100.00-100.00) |
| c8g.2xlarge | bifrost | overhead | 20000 | 3 | 15653 (15616-15678) | 1859.36 (1843.24-1871.37) | 2472.89 (2406.45-2511.38) | 78.26 (78.08-78.39) |
| c8g.2xlarge | agentrouter | overhead | 20000 | 3 | 11762 (11676-11830) | 82.64 (82.14-83.29) | 121.29 (120.49-122.50) | 58.81 (58.38-59.15) |
| c8g.2xlarge | litellm | overhead | 20000 | 3 | 608 (520-690) | 29949.16 (25190.84-35824.48) | 55228.36 (49145.56-58353.12) | 3.04 (2.60-3.45) |
| c8g.4xlarge | direct | lin | max | 3 | 52460 (42780-70496) | 0.33 (0.21-0.38) | 3.60 (2.97-3.97) | 100.00 (100.00-100.00) |
| c8g.4xlarge | direct | lin | 3000 | 3 | 2999 (2999-2999) | 0.39 (0.38-0.39) | 1.04 (1.03-1.04) | 100.00 (100.00-100.00) |
| c8g.4xlarge | bifrost | lin | max | 3 | 24121 (23897-24488) | 0.88 (0.88-0.88) | 9.13 (8.46-9.93) | 100.00 (100.00-100.00) |
| c8g.4xlarge | bifrost | lin | 3000 | 3 | 2999 (2999-2999) | 1.04 (1.04-1.05) | 2.97 (2.80-3.10) | 100.00 (100.00-100.00) |
| c8g.4xlarge | agentrouter | lin | max | 3 | 16401 (16266-16472) | 1.88 (1.86-1.89) | 3.60 (3.46-3.68) | 100.00 (100.00-100.00) |
| c8g.4xlarge | agentrouter | lin | 3000 | 3 | 2999 (2999-2999) | 1.86 (1.84-1.88) | 2.94 (2.89-2.98) | 100.00 (100.00-100.00) |
| c8g.4xlarge | litellm | lin | max | 3 | 1244 (1222-1269) | 24.51 (23.98-25.34) | 49.82 (39.65-68.81) | 100.00 (100.00-100.00) |
| c8g.4xlarge | litellm | lin | 3000 | 3 | 1249 (1242-1256) | 25.19 (24.81-25.55) | 36.98 (36.95-37.01) | 100.00 (100.00-100.00) |
| c8g.4xlarge | agentgateway | lin | max | 3 | 37874 (36188-38791) | 0.77 (0.76-0.78) | 1.84 (1.53-2.44) | 100.00 (100.00-100.00) |
| c8g.4xlarge | agentgateway | lin | 3000 | 3 | 2999 (2999-2999) | 0.78 (0.78-0.79) | 1.25 (1.21-1.28) | 100.00 (100.00-100.00) |
| c8g.4xlarge | direct | overhead | 20000 | 3 | 20000 (20000-20000) | 60.55 (60.52-60.58) | 94.34 (85.20-101.30) | 100.00 (100.00-100.00) |
| c8g.4xlarge | bifrost | overhead | 20000 | 3 | 20000 (20000-20000) | 61.23 (61.20-61.25) | 161.42 (155.14-169.23) | 100.00 (100.00-100.00) |
| c8g.4xlarge | agentrouter | overhead | 20000 | 3 | 15566 (15529-15594) | 63.66 (63.54-63.73) | 82.86 (81.36-84.03) | 77.83 (77.65-77.97) |
| c8g.4xlarge | litellm | overhead | 20000 | 3 | 1361 (1319-1417) | 8986.60 (8733.45-9124.05) | 58685.33 (58332.58-58869.82) | 6.81 (6.59-7.09) |
| c8g.4xlarge | agentgateway | overhead | 20000 | 3 | 20000 (20000-20000) | 60.80 (60.79-60.81) | 112.63 (108.37-117.37) | 100.00 (100.00-100.00) |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|
| c8g.2xlarge | arm64 | 0.4152 | agentgateway | 20000 | 0.006 |
| c8g.2xlarge | arm64 | 0.4152 | agentrouter | 10000 | 0.012 |
| c8g.2xlarge | arm64 | 0.4152 | bifrost | 10000 | 0.012 |
| c8g.2xlarge | arm64 | 0.4152 | litellm | none | n/a |
| c8g.4xlarge | arm64 | 0.8304 | agentgateway | 20000 | 0.012 |
| c8g.4xlarge | arm64 | 0.8304 | agentrouter | 10000 | 0.023 |
| c8g.4xlarge | arm64 | 0.8304 | bifrost | 20000 | 0.012 |
| c8g.4xlarge | arm64 | 0.8304 | litellm | none | n/a |

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c8g.2xlarge | 44 | 8 / 43 | 5 | none |
| c8g.4xlarge | 44 | 14 / 52 | 8 | none |

Mock LLM peak CPU across all runs: 1025% of 3200% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
