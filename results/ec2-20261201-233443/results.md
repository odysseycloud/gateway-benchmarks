# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261201-233443

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.4xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Lin Sun's method (fortio, 32 connections, instant mock, 1 KB)

| Host | Gateway | Test | Throughput (req/s) | p50 ms | p90 ms | p99 ms | Success % | Avg CPU % | Peak CPU % | Avg mem MiB | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | direct | max, 3 s | 79594 | 0.26 | 0.99 | 1.78 | 100.00 | - | - | - | - | - |
| c8g.xlarge | direct | 3000 QPS, 30 s | 2999 | 0.29 | 0.56 | 0.89 | 100.00 | - | - | - | - | - |
| c8g.xlarge | agentgateway | max, 3 s | 31673 | 0.99 | 1.35 | 1.82 | 100.00 | - | - | - | - | - |
| c8g.xlarge | agentgateway | 3000 QPS, 30 s | 2999 | 0.93 | 1.12 | 1.38 | 100.00 | - | - | - | - | - |
| c8g.xlarge | bifrost | max, 3 s | 9844 | 2.72 | 5.53 | 11.66 | 100.00 | - | - | - | - | - |
| c8g.xlarge | bifrost | 3000 QPS, 30 s | 2999 | 2.15 | 2.95 | 6.11 | 100.00 | - | - | - | - | - |
| c8g.xlarge | agentrouter | max, 3 s | 6529 | 4.71 | 6.55 | 10.74 | 100.00 | - | - | - | - | config: tuned |
| c8g.xlarge | agentrouter | 3000 QPS, 30 s | 2999 | 4.08 | 4.79 | 7.03 | 100.00 | - | - | - | - | config: tuned |
| c8g.xlarge | litellm | max, 3 s | 344 | 24.40 | 269.10 | 334.31 | 100.00 | - | - | - | - | - |
| c8g.xlarge | litellm | 3000 QPS, 30 s | 349 | 102.98 | 180.64 | 198.11 | 100.00 | - | - | - | - | - |

## Overhead (fixed rate, 60 ms mock, 1 KB, non-streaming)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | agentgateway | 500 | 500 | 100.00 | 60.59 | 61.45 | +0.37 | +0.28 | - | - | - | 0.115 | - |
| c8g.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.77 | 61.49 | +0.31 | +0.42 | - | - | - | 0.029 | - |
| c8g.xlarge | bifrost | 500 | 500 | 100.00 | 60.89 | 61.72 | +0.67 | +0.56 | - | - | - | 0.115 | - |
| c8g.xlarge | bifrost | 2000 | 2000 | 100.00 | 60.98 | 61.88 | +0.52 | +0.82 | - | - | - | 0.029 | - |
| c8g.xlarge | agentrouter | 500 | 500 | 100.00 | 61.50 | 62.38 | +1.28 | +1.22 | - | - | - | 0.115 | config: tuned |
| c8g.xlarge | agentrouter | 2000 | 2000 | 100.00 | 61.64 | 65.29 | +1.18 | +4.22 | - | - | - | 0.029 | config: tuned |
| c8g.xlarge | litellm | 500 | 500 | 100.00 | 1522.30 | 10520.50 | +1462.08 | +10459.34 | - | - | - | 0.115 | - |
| c8g.xlarge | litellm | 2000 | 1623 | 81.14 | 27776.83 | 51282.19 | n/a | n/a | - | - | - | n/a | - |

## Large prompts (64 KB requests, 60 ms mock, 1000 RPS)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | agentgateway | 1000 | 1000 | 100.00 | 61.34 | 62.31 | +0.44 | +0.59 | - | - | - | 0.058 | - |
| c8g.xlarge | bifrost | 1000 | 1000 | 100.00 | 61.97 | 63.41 | +1.07 | +1.69 | - | - | - | 0.058 | - |
| c8g.xlarge | agentrouter | 1000 | 0 | 0.00 | 0.00 | 0.00 | n/a | n/a | - | - | - | n/a | config: tuned |
| c8g.xlarge | litellm | 1000 | 790 | 78.95 | 8617.28 | 24468.28 | n/a | n/a | - | - | - | n/a | - |

## Anthropic Messages API (/v1/messages, 60 ms mock, 1 KB, 2000 RPS)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.76 | 61.48 | +0.23 | +0.39 | - | - | - | 0.029 | - |
| c8g.xlarge | bifrost | 2000 | 2000 | 100.00 | 60.94 | 62.73 | +0.41 | +1.63 | - | - | - | 0.029 | - |
| c8g.xlarge | litellm | 2000 | 1586 | 79.31 | 22758.04 | 49234.24 | n/a | n/a | - | - | - | n/a | - |

## Realistic (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)

The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over.

| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | direct | 200 | 198 | 98.75 | 11 | 14 | 0 | 558.3 | 991.8 | 2776.8 | 4897.0 | 565 | - | - | - | - |
| c8g.xlarge | agentgateway | 200 | 198 | 99.15 | 9 | 8 | 0 | 516.3 | 993.6 | 2561.9 | 4909.0 | 547 | - | - | - | - |
| c8g.xlarge | bifrost | 200 | 198 | 98.90 | 6 | 16 | 0 | 554.9 | 994.0 | 2750.2 | 4910.6 | 575 | - | - | - | - |
| c8g.xlarge | agentrouter | 200 | 198 | 99.15 | 12 | 5 | 0 | 534.7 | 993.9 | 2645.9 | 4904.3 | 573 | - | - | - | config: tuned |
| c8g.xlarge | litellm | 200 | 200 | 100.00 | 0 | 0 | 0 | 8932.1 | 12221.6 | 12134.6 | 17297.8 | 1841 | - | - | - | - |

## Which LiteLLM code path served each scenario

Checked per run with a probe request: LiteLLM's Rust path adds an x-litellm-rust: true response header.

| Host | Scenario | Load | Path |
|---|---|---|---|
| c8g.xlarge | lin | max | python |
| c8g.xlarge | lin | 3000 | python |
| c8g.xlarge | overhead | 500 | python |
| c8g.xlarge | overhead | 2000 | python |
| c8g.xlarge | realistic | 200 | python |
| c8g.xlarge | largeprompt | 1000 | python |
| c8g.xlarge | anthropic | 2000 | python |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|
| c8g.xlarge | arm64 | 0.2076 | agentgateway | 2000 | 0.029 |
| c8g.xlarge | arm64 | 0.2076 | agentrouter | 2000 | 0.029 |
| c8g.xlarge | arm64 | 0.2076 | bifrost | 2000 | 0.029 |
| c8g.xlarge | arm64 | 0.2076 | litellm | 500 | 0.115 |

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c8g.xlarge | 27 | - / - | 1 | none |

Mock LLM peak CPU across all runs: 0% of 1600% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
