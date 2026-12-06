# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261207-003057

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.4xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Lin Sun's method (fortio, 32 connections, instant mock, 1 KB)

| Host | Gateway | Test | Throughput (req/s) | p50 ms | p90 ms | p99 ms | Success % | Avg CPU % | Peak CPU % | Avg mem MiB | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | direct | max, 3 s | 76751 | 0.28 | 1.02 | 1.83 | 100.00 | - | - | - | - | - |
| c8g.xlarge | direct | 3000 QPS, 30 s | 2999 | 0.29 | 0.58 | 0.93 | 100.00 | - | - | - | - | - |
| c8g.xlarge | litellm | max, 3 s | 342 | 101.42 | 181.34 | 199.33 | 100.00 | 201 | 382 | 5249 | 5252 | - |
| c8g.xlarge | litellm | 3000 QPS, 30 s | 341 | 30.43 | 266.29 | 318.30 | 100.00 | 348 | 396 | 5264 | 5265 | - |

## Overhead (fixed rate, 60 ms mock, 1 KB, non-streaming)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | litellm | 500 | 500 | 100.00 | 1751.00 | 10543.16 | +1690.77 | +10481.99 | 374 | 385 | 5306 | 0.115 | - |
| c8g.xlarge | litellm | 2000 | 1639 | 81.95 | 28870.17 | 56437.89 | n/a | n/a | 372 | 384 | 5313 | n/a | - |

## Large prompts (64 KB requests, 60 ms mock, 1000 RPS)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | litellm | 1000 | 716 | 71.62 | 8642.86 | 23708.62 | n/a | n/a | 376 | 384 | 5314 | n/a | - |

## Anthropic Messages API (/v1/messages, 60 ms mock, 1 KB, fixed rate)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | litellm | 2000 | 1499 | 74.94 | 23844.64 | 49188.10 | n/a | n/a | 391 | 402 | 5370 | n/a | - |

## Realistic (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)

The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over.

| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | direct | 200 | 198 | 99.10 | 10 | 8 | 0 | 531.8 | 994.4 | 2640.0 | 4912.2 | 553 | - | - | - | - |
| c8g.xlarge | litellm | 200 | 198 | 99.15 | 9 | 8 | 0 | 6393.7 | 9323.9 | 10309.8 | 15230.5 | 1733 | 362 | 375 | 5619 | - |

## Which LiteLLM code path served each scenario

Checked per run with a probe request: an x-litellm-rust: true response header means Rust answered (LiteLLM's Rust front door, LITELLM_RUST_FIRST, >= 1.112.0).
No header is not proof of pure Python: from 1.111, /v1/messages to an Anthropic model always makes the model call in LiteLLM's in-process Rust core, which does not set the header on Messages responses. OpenAI-format routes are Python.

| Host | Scenario | Load | Path |
|---|---|---|---|
| c8g.xlarge | lin | max | python-server |
| c8g.xlarge | lin | 3000 | python-server |
| c8g.xlarge | overhead | 500 | python-server |
| c8g.xlarge | overhead | 2000 | python-server |
| c8g.xlarge | realistic | 200 | python-server |
| c8g.xlarge | largeprompt | 1000 | python-server |
| c8g.xlarge | anthropic | 2000 | python-server |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|
| c8g.xlarge | arm64 | 0.2076 | litellm | 500 | 0.115 |

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c8g.xlarge | 7 | 6 / 7 | 1 | none |

Mock LLM peak CPU across all runs: 751% of 1600% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
