# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261207-094736

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.8xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Lin Sun's method (fortio, 32 connections, instant mock, 1 KB)

| Host | Gateway | Test | Throughput (req/s) | p50 ms | p90 ms | p99 ms | Success % | Avg CPU % | Peak CPU % | Avg mem MiB | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.2xlarge | direct | max, 3 s, /v1/messages | 48373 | 0.35 | 1.72 | 3.50 | 100.00 | - | - | - | - | - |
| c8g.2xlarge | direct | 3000 QPS, 30 s, /v1/messages | 2999 | 0.38 | 0.68 | 1.02 | 100.00 | - | - | - | - | - |
| c8g.2xlarge | agentgateway | max, 3 s, /v1/messages | 38286 | 0.76 | 1.22 | 1.92 | 100.00 | 245 | 494 | 28 | 31 | - |
| c8g.2xlarge | agentgateway | 3000 QPS, 30 s, /v1/messages | 2999 | 0.78 | 1.04 | 1.31 | 100.00 | 38 | 43 | 23 | 24 | - |
| c8g.2xlarge | bifrost | max, 3 s, /v1/messages | 19314 | 1.39 | 2.67 | 6.19 | 100.00 | 459 | 780 | 639 | 738 | - |
| c8g.2xlarge | bifrost | 3000 QPS, 30 s, /v1/messages | 2999 | 1.28 | 1.81 | 2.97 | 100.00 | 122 | 146 | 634 | 675 | - |
| c8g.2xlarge | litellm | max, 3 s, /v1/messages | 7862 | 3.93 | 5.67 | 8.13 | 100.00 | 256 | 516 | 9689 | 9693 | - |
| c8g.2xlarge | litellm | 3000 QPS, 30 s, /v1/messages | 2999 | 2.88 | 4.17 | 4.61 | 100.00 | 192 | 209 | 9683 | 9689 | - |
| c8g.4xlarge | direct | max, 3 s, /v1/messages | 48298 | 0.35 | 1.72 | 3.49 | 100.00 | - | - | - | - | - |
| c8g.4xlarge | direct | 3000 QPS, 30 s, /v1/messages | 2999 | 0.38 | 0.67 | 1.01 | 100.00 | - | - | - | - | - |
| c8g.4xlarge | bifrost | max, 3 s, /v1/messages | 25269 | 0.84 | 1.88 | 8.90 | 100.00 | 572 | 1149 | 749 | 840 | - |
| c8g.4xlarge | bifrost | 3000 QPS, 30 s, /v1/messages | 2999 | 0.91 | 1.20 | 2.48 | 100.00 | 150 | 184 | 653 | 733 | - |
| c8g.4xlarge | litellm | max, 3 s, /v1/messages | 10018 | 3.18 | 4.08 | 4.94 | 100.00 | 342 | 692 | 18015 | 18024 | - |
| c8g.4xlarge | litellm | 3000 QPS, 30 s, /v1/messages | 2999 | 2.64 | 3.73 | 3.98 | 100.00 | 197 | 221 | 17995 | 17996 | - |
| c8g.4xlarge | agentgateway | max, 3 s, /v1/messages | 46388 | 0.60 | 1.12 | 1.51 | 100.00 | 400 | 673 | 41 | 45 | - |
| c8g.4xlarge | agentgateway | 3000 QPS, 30 s, /v1/messages | 2999 | 0.62 | 0.90 | 1.12 | 100.00 | 43 | 47 | 30 | 31 | - |

## Anthropic Messages API (/v1/messages, 60 ms mock, 1 KB, fixed rate)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.2xlarge | agentgateway | 5000 | 5000 | 100.00 | 60.83 | 64.71 | +0.46 | +0.06 | 89 | 91 | 214 | 0.023 | - |
| c8g.2xlarge | agentgateway | 10000 | 10000 | 100.00 | 60.78 | 69.80 | +0.38 | +0.02 | 175 | 180 | 560 | 0.012 | - |
| c8g.2xlarge | agentgateway | 20000 | 20000 | 100.00 | 60.81 | 124.66 | +0.27 | +32.46 | 338 | 352 | 1324 | 0.006 | - |
| c8g.2xlarge | bifrost | 5000 | 5000 | 100.00 | 60.96 | 68.27 | +0.59 | +3.62 | 257 | 276 | 1235 | 0.023 | - |
| c8g.2xlarge | bifrost | 10000 | 10000 | 100.00 | 61.05 | 107.09 | +0.64 | +37.31 | 455 | 467 | 2976 | 0.012 | - |
| c8g.2xlarge | bifrost | 20000 | 15221 | 76.10 | 1936.26 | 2658.73 | n/a | n/a | 792 | 823 | 8825 | n/a | - |
| c8g.2xlarge | litellm | 5000 | 5000 | 100.00 | 61.50 | 63.34 | +1.12 | -1.31 | 381 | 400 | 9956 | 0.023 | - |
| c8g.2xlarge | litellm | 10000 | 0 | 0.00 | 0.00 | 0.00 | n/a | n/a | - | - | - | n/a | crashed: out of memory |
| c8g.2xlarge | litellm | 20000 | 0 | 0.00 | 0.00 | 0.00 | n/a | n/a | - | - | - | n/a | crashed: out of memory |
| c8g.4xlarge | bifrost | 5000 | 5000 | 100.00 | 60.86 | 68.11 | +0.46 | +4.11 | 278 | 300 | 1255 | 0.046 | - |
| c8g.4xlarge | bifrost | 10000 | 10000 | 100.00 | 60.85 | 80.91 | +0.45 | +11.03 | 484 | 532 | 2711 | 0.023 | - |
| c8g.4xlarge | bifrost | 20000 | 20000 | 100.00 | 61.28 | 150.65 | +0.73 | +57.61 | 910 | 973 | 5277 | 0.012 | - |
| c8g.4xlarge | litellm | 5000 | 5000 | 100.00 | 61.17 | 62.57 | +0.77 | -1.43 | 367 | 374 | 18266 | 0.046 | - |
| c8g.4xlarge | litellm | 10000 | 10000 | 100.00 | 1650.91 | 4378.91 | +1590.51 | +4309.02 | 773 | 789 | 21926 | 0.023 | - |
| c8g.4xlarge | litellm | 20000 | 10125 | 50.63 | 3487.46 | 5589.55 | n/a | n/a | 805 | 944 | 23298 | n/a | - |
| c8g.4xlarge | agentgateway | 5000 | 5000 | 100.00 | 60.81 | 64.86 | +0.41 | +0.86 | 85 | 87 | 167 | 0.046 | - |
| c8g.4xlarge | agentgateway | 10000 | 10000 | 100.00 | 60.78 | 67.85 | +0.38 | -2.03 | 171 | 173 | 464 | 0.023 | - |
| c8g.4xlarge | agentgateway | 20000 | 20000 | 100.00 | 60.75 | 113.47 | +0.20 | +20.44 | 333 | 345 | 1191 | 0.012 | - |

## Which LiteLLM code path served each scenario

Checked per run with a probe request: an x-litellm-rust: true response header means Rust answered (LiteLLM's Rust front door, LITELLM_RUST_FIRST, >= 1.112.0).
No header is not proof of pure Python: from 1.111, /v1/messages to an Anthropic model always makes the model call in LiteLLM's in-process Rust core, which does not set the header on Messages responses. OpenAI-format routes are Python.

| Host | Scenario | Load | Path |
|---|---|---|---|
| c8g.2xlarge | linanthropic | max | rust-gateway |
| c8g.2xlarge | linanthropic | 3000 | rust-gateway |
| c8g.2xlarge | anthropic | 5000 | rust-gateway |
| c8g.2xlarge | anthropic | 10000 | python-server |
| c8g.2xlarge | anthropic | 20000 | python-server |
| c8g.4xlarge | linanthropic | max | rust-gateway |
| c8g.4xlarge | linanthropic | 3000 | rust-gateway |
| c8g.4xlarge | anthropic | 5000 | rust-gateway |
| c8g.4xlarge | anthropic | 10000 | rust-gateway |
| c8g.4xlarge | anthropic | 20000 | rust-gateway |

## Repeatability (headline tests run 3 times)

Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets.

| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |
|---|---|---|---|---|---|---|---|---|
| c8g.2xlarge | direct | linanthropic | max | 3 | 55531 (48373-66802) | 0.32 (0.25-0.35) | 3.20 (2.84-3.50) | 100.00 (100.00-100.00) |
| c8g.2xlarge | direct | linanthropic | 3000 | 3 | 2999 (2999-2999) | 0.38 (0.38-0.38) | 1.01 (1.01-1.02) | 100.00 (100.00-100.00) |
| c8g.2xlarge | agentgateway | linanthropic | max | 3 | 38286 (38052-38521) | 0.76 (0.76-0.76) | 1.92 (1.91-1.94) | 100.00 (100.00-100.00) |
| c8g.2xlarge | agentgateway | linanthropic | 3000 | 3 | 2999 (2999-2999) | 0.78 (0.78-0.79) | 1.33 (1.31-1.35) | 100.00 (100.00-100.00) |
| c8g.2xlarge | bifrost | linanthropic | max | 3 | 19304 (19241-19358) | 1.38 (1.37-1.39) | 6.40 (6.19-6.80) | 100.00 (100.00-100.00) |
| c8g.2xlarge | bifrost | linanthropic | 3000 | 3 | 2999 (2999-2999) | 1.29 (1.28-1.30) | 3.06 (2.97-3.15) | 100.00 (100.00-100.00) |
| c8g.2xlarge | litellm | linanthropic | max | 3 | 7780 (7625-7862) | 3.98 (3.93-4.06) | 8.02 (7.87-8.13) | 100.00 (100.00-100.00) |
| c8g.2xlarge | litellm | linanthropic | 3000 | 3 | 2999 (2999-2999) | 2.87 (2.85-2.89) | 4.60 (4.50-4.69) | 100.00 (100.00-100.00) |
| c8g.4xlarge | direct | linanthropic | max | 3 | 55674 (48298-68270) | 0.31 (0.24-0.35) | 3.23 (2.82-3.49) | 100.00 (100.00-100.00) |
| c8g.4xlarge | direct | linanthropic | 3000 | 3 | 2999 (2999-2999) | 0.38 (0.38-0.38) | 1.01 (1.00-1.01) | 100.00 (100.00-100.00) |
| c8g.4xlarge | bifrost | linanthropic | max | 3 | 25622 (25269-25835) | 0.85 (0.84-0.86) | 8.21 (7.79-8.90) | 100.00 (100.00-100.00) |
| c8g.4xlarge | bifrost | linanthropic | 3000 | 3 | 2999 (2999-2999) | 0.91 (0.90-0.92) | 2.53 (2.48-2.61) | 100.00 (100.00-100.00) |
| c8g.4xlarge | litellm | linanthropic | max | 3 | 10439 (10018-10720) | 3.05 (2.96-3.18) | 4.80 (4.69-4.94) | 100.00 (100.00-100.00) |
| c8g.4xlarge | litellm | linanthropic | 3000 | 3 | 2999 (2999-2999) | 2.65 (2.63-2.68) | 3.98 (3.98-3.99) | 100.00 (100.00-100.00) |
| c8g.4xlarge | agentgateway | linanthropic | max | 3 | 46511 (46126-47020) | 0.60 (0.59-0.60) | 1.51 (1.49-1.53) | 100.00 (100.00-100.00) |
| c8g.4xlarge | agentgateway | linanthropic | 3000 | 3 | 2999 (2999-2999) | 0.62 (0.62-0.62) | 1.10 (1.09-1.12) | 100.00 (100.00-100.00) |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c8g.2xlarge | 27 | 28 / 88 | 0 | litellm anthropic 10000 r1 (oom), litellm anthropic 20000 r1 (oom) |
| c8g.4xlarge | 27 | 24 / 198 | 0 | none |

Mock LLM peak CPU across all runs: 1037% of 3200% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
