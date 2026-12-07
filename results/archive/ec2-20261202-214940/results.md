# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261202-214940

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.4xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Lin Sun's method (fortio, 32 connections, instant mock, 1 KB)

| Host | Gateway | Test | Throughput (req/s) | p50 ms | p90 ms | p99 ms | Success % | Avg CPU % | Peak CPU % | Avg mem MiB | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | direct | max, 3 s, /v1/messages | 78868 | 0.26 | 0.99 | 1.79 | 100.00 | - | - | - | - | - |
| c8g.xlarge | direct | 3000 QPS, 30 s, /v1/messages | 2999 | 0.26 | 0.56 | 0.93 | 100.00 | - | - | - | - | - |
| c8g.xlarge | agentgateway | max, 3 s, /v1/messages | 34025 | 0.93 | 1.26 | 1.64 | 100.00 | 215 | 363 | 21 | 22 | - |
| c8g.xlarge | agentgateway | 3000 QPS, 30 s, /v1/messages | 2999 | 0.89 | 1.07 | 1.33 | 100.00 | 34 | 36 | 18 | 19 | - |
| c8g.xlarge | litellm | max, 3 s, /v1/messages | 297 | 87.60 | 168.45 | 204.91 | 100.00 | 264 | 398 | 5608 | 5626 | - |
| c8g.xlarge | litellm | 3000 QPS, 30 s, /v1/messages | 279 | 101.48 | 249.98 | 282.27 | 100.00 | 372 | 404 | 5656 | 5656 | - |

## Anthropic Messages API (/v1/messages, 60 ms mock, 1 KB, 2000 RPS)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.77 | 61.51 | +0.41 | +0.36 | 36 | 38 | 69 | 0.029 | - |
| c8g.xlarge | litellm | 2000 | 0 | 0.00 | 0.00 | 0.00 | n/a | n/a | 225 | 410 | 6011 | n/a | crashed: out of memory |

## Which LiteLLM code path served each scenario

Checked per run with a probe request: an x-litellm-rust: true response header means Rust answered (LiteLLM's Rust front door, LITELLM_RUST_FIRST, >= 1.112.0).
No header is not proof of pure Python: from 1.111, /v1/messages to an Anthropic model always makes the model call in LiteLLM's in-process Rust core, which does not set the header on Messages responses. OpenAI-format routes are Python.

| Host | Scenario | Load | Path |
|---|---|---|---|
| c8g.xlarge | linanthropic | max | python |
| c8g.xlarge | linanthropic | 3000 | python |
| c8g.xlarge | anthropic | 2000 | python |

## Repeatability (headline tests run 3 times)

Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets.

| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |
|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | direct | linanthropic | max | 3 | 78103 (77214-78868) | 0.26 (0.25-0.27) | 1.86 (1.79-1.92) | 100.00 (100.00-100.00) |
| c8g.xlarge | direct | linanthropic | 3000 | 3 | 2999 (2999-2999) | 0.26 (0.26-0.26) | 0.93 (0.93-0.93) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentgateway | linanthropic | max | 3 | 34028 (33963-34096) | 0.93 (0.93-0.93) | 1.60 (1.57-1.64) | 100.00 (100.00-100.00) |
| c8g.xlarge | agentgateway | linanthropic | 3000 | 3 | 2999 (2999-2999) | 0.90 (0.89-0.91) | 1.34 (1.33-1.35) | 100.00 (100.00-100.00) |
| c8g.xlarge | litellm | linanthropic | max | 3 | 291 (287-297) | 97.74 (85.64-120.00) | 205.11 (164.95-245.47) | 100.00 (100.00-100.00) |
| c8g.xlarge | litellm | linanthropic | 3000 | 3 | 277 (275-279) | 108.91 (100.95-124.31) | 213.06 (171.08-282.27) | 100.00 (100.00-100.00) |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c8g.xlarge | 14 | 6 / 22 | 0 | litellm anthropic 2000 r1 (oom) |

Mock LLM peak CPU across all runs: 747% of 1600% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
