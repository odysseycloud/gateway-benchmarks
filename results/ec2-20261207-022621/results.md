# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261207-022621

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.4xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Realistic on the Anthropic Messages API (/v1/messages) (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)

The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over.

| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | direct | 500 | 495 | 98.98 | 141 | 164 | 0 | 548.4 | 991.8 | 2717.8 | 4900.6 | 1427 | - | - | - | - |
| c8g.xlarge | direct | 1000 | 990 | 98.97 | 307 | 314 | 0 | 550.7 | 992.0 | 2730.8 | 4901.3 | 2779 | - | - | - | - |
| c8g.xlarge | direct | 2000 | 1980 | 99.00 | 579 | 619 | 0 | 550.0 | 991.6 | 2726.4 | 4898.6 | 5518 | - | - | - | - |
| c8g.xlarge | litellm | 500 | 4 | 0.90 | 1 | 3602 | 26128 | 33702.6 | 55145.4 | 37240.6 | 56068.9 | 24006 | 374 | 401 | 6143 | crashed: out of memory |
| c8g.xlarge | litellm | 1000 | 0 | 0.00 | 0 | 2502 | 57498 | 0.0 | 0.0 | 0.0 | 0.0 | 30000 | 316 | 396 | 6085 | crashed: out of memory |
| c8g.xlarge | litellm | 2000 | 0 | 0.00 | 0 | 1101 | 118899 | 0.0 | 0.0 | 0.0 | 0.0 | 30000 | 279 | 392 | 6142 | crashed: out of memory |

## Which LiteLLM code path served each scenario

Checked per run with a probe request: an x-litellm-rust: true response header means Rust answered (LiteLLM's Rust front door, LITELLM_RUST_FIRST, >= 1.112.0).
No header is not proof of pure Python: from 1.111, /v1/messages to an Anthropic model always makes the model call in LiteLLM's in-process Rust core, which does not set the header on Messages responses. OpenAI-format routes are Python.

| Host | Scenario | Load | Path |
|---|---|---|---|
| c8g.xlarge | realisticanthropic | 500 | python-server |
| c8g.xlarge | realisticanthropic | 1000 | python-server |
| c8g.xlarge | realisticanthropic | 2000 | python-server |

## Repeatability (headline tests run 3 times)

Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets.

| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |
|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | direct | realisticanthropic | 2000 | 3 | 1980 (1979-1980) | 2728.54 (2720.95-2738.27) | 4899.08 (4898.63-4899.61) | 98.99 (98.96-99.00) |
| c8g.xlarge | litellm | realisticanthropic | 2000 | 3 | 0 (0-0) | 0.00 (0.00-0.00) | 0.00 (0.00-0.00) | 0.00 (0.00-0.00) |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c8g.xlarge | 5 | 4 / 5 | 0 | litellm realisticanthropic 500 r1 (oom), litellm realisticanthropic 1000 r1 (oom), litellm realisticanthropic 2000 r1 (oom), litellm realisticanthropic 2000 r2 (oom), litellm realisticanthropic 2000 r3 (oom) |

Mock LLM peak CPU across all runs: 207% of 1600% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
