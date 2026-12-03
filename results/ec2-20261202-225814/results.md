# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261202-225814

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.4xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Lin Sun's method (fortio, 32 connections, instant mock, 1 KB)

| Host | Gateway | Test | Throughput (req/s) | p50 ms | p90 ms | p99 ms | Success % | Avg CPU % | Peak CPU % | Avg mem MiB | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c7i.xlarge | direct | max, 3 s, /v1/messages | 79495 | 0.25 | 1.00 | 1.77 | 100.00 | - | - | - | - | - |
| c7i.xlarge | direct | 3000 QPS, 30 s, /v1/messages | 2999 | 0.26 | 0.54 | 0.88 | 100.00 | - | - | - | - | - |
| c7i.xlarge | litellm | max, 3 s, /v1/messages | 242 | 103.01 | 263.28 | 297.69 | 100.00 | 235 | 390 | 5559 | 5575 | - |
| c7i.xlarge | litellm | 3000 QPS, 30 s, /v1/messages | 246 | 113.58 | 238.37 | 262.07 | 100.00 | 363 | 403 | 5574 | 5576 | - |
| c8g.xlarge | direct | max, 3 s, /v1/messages | 77926 | 0.27 | 1.00 | 1.80 | 100.00 | - | - | - | - | - |
| c8g.xlarge | direct | 3000 QPS, 30 s, /v1/messages | 2999 | 0.27 | 0.57 | 0.89 | 100.00 | - | - | - | - | - |
| c8g.xlarge | litellm | max, 3 s, /v1/messages | 342 | 102.24 | 157.91 | 170.43 | 100.00 | 313 | 392 | 5650 | 5650 | - |
| c8g.xlarge | litellm | 3000 QPS, 30 s, /v1/messages | 328 | 73.97 | 161.73 | 196.88 | 100.00 | 374 | 402 | 5656 | 5659 | - |

## Which LiteLLM code path served each scenario

Checked per run with a probe request: an x-litellm-rust: true response header means Rust answered (LiteLLM's Rust front door, LITELLM_RUST_FIRST, >= 1.112.0).
No header is not proof of pure Python: from 1.111, /v1/messages to an Anthropic model always makes the model call in LiteLLM's in-process Rust core, which does not set the header on Messages responses. OpenAI-format routes are Python.

| Host | Scenario | Load | Path |
|---|---|---|---|
| c7i.xlarge | linanthropic | max | python |
| c7i.xlarge | linanthropic | 3000 | python |
| c8g.xlarge | linanthropic | max | python |
| c8g.xlarge | linanthropic | 3000 | python |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c7i.xlarge | 2 | 4 / 6 | 0 | none |
| c8g.xlarge | 2 | 6 / 6 | 0 | none |

Mock LLM peak CPU across all runs: 748% of 1600% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
