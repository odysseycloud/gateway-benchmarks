# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261207-181356

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.8xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Realistic on the Anthropic Messages API (/v1/messages) (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)

The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over.

| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.4xlarge | direct | 6000 | 5940 | 99.00 | 1808 | 1801 | 0 | 554.3 | 994.0 | 2796.1 | 4961.9 | 17151 | - | - | - | - |
| c8g.4xlarge | direct | 8000 | 7920 | 99.00 | 2467 | 2313 | 0 | 557.1 | 996.6 | 2834.7 | 5019.7 | 23175 | - | - | - | - |
| c8g.4xlarge | agentgateway | 6000 | 5943 | 99.04 | 1667 | 1782 | 0 | 555.0 | 994.8 | 2774.2 | 4987.7 | 17330 | 795 | 809 | 2132 | - |
| c8g.4xlarge | agentgateway | 8000 | 7920 | 99.00 | 2358 | 2454 | 0 | 557.8 | 997.8 | 2823.6 | 5010.8 | 23196 | 1048 | 1070 | 2824 | - |
| c8g.4xlarge | litellm | 6000 | 5035 | 83.91 | 1 | 0 | 57921 | 759.3 | 1593.3 | 5822.1 | 8381.2 | 30000 | 1101 | 1142 | 22697 | - |
| c8g.4xlarge | litellm | 8000 | 5153 | 64.42 | 0 | 0 | 170794 | 752.2 | 1598.4 | 5696.1 | 8241.9 | 30000 | 1113 | 1133 | 22818 | - |

## Which LiteLLM code path served each scenario

Checked per run with a probe request: an x-litellm-rust: true response header means Rust answered (LiteLLM's Rust front door, LITELLM_RUST_FIRST, >= 1.112.0).
No header is not proof of pure Python: from 1.111, /v1/messages to an Anthropic model always makes the model call in LiteLLM's in-process Rust core, which does not set the header on Messages responses. OpenAI-format routes are Python.

| Host | Scenario | Load | Path |
|---|---|---|---|
| c8g.4xlarge | realisticanthropic | 6000 | rust-gateway |
| c8g.4xlarge | realisticanthropic | 8000 | rust-gateway |

## Repeatability (headline tests run 3 times)

Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets.

| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |
|---|---|---|---|---|---|---|---|---|
| c8g.4xlarge | direct | realisticanthropic | 8000 | 3 | 7921 (7920-7921) | 2827.48 (2821.41-2834.68) | 5005.23 (4992.38-5019.74) | 99.01 (99.00-99.02) |
| c8g.4xlarge | agentgateway | realisticanthropic | 8000 | 3 | 7920 (7920-7921) | 2822.08 (2820.56-2823.57) | 5012.40 (5002.99-5023.44) | 99.00 (99.00-99.01) |
| c8g.4xlarge | litellm | realisticanthropic | 8000 | 3 | 5136 (5095-5161) | 5716.00 (5690.23-5761.67) | 8262.97 (8221.99-8324.99) | 64.20 (63.68-64.51) |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c8g.4xlarge | 8 | 94 / 144 | 4 | none |

Mock LLM peak CPU across all runs: 1124% of 3200% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
