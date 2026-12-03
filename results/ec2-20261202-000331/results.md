# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261202-000331

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.4xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Overhead (fixed rate, 60 ms mock, 1 KB, non-streaming)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | agentgateway | 500 | 500 | 100.00 | 60.75 | 61.53 | +0.53 | +0.37 | - | - | - | 0.115 | - |
| c8g.xlarge | agentgateway | 2000 | 2000 | 100.00 | 60.95 | 61.57 | +0.43 | +0.48 | - | - | - | 0.029 | - |
| c8g.xlarge | agentrouter | 500 | 500 | 100.00 | 61.53 | 62.24 | +1.32 | +1.08 | - | - | - | 0.115 | config: tuned |
| c8g.xlarge | agentrouter | 2000 | 2000 | 100.00 | 61.59 | 64.79 | +1.08 | +3.70 | - | - | - | 0.029 | config: tuned |
| c8g.xlarge | litellm | 500 | 500 | 100.00 | 788.70 | 1185.65 | +728.49 | +1124.49 | - | - | - | 0.115 | - |
| c8g.xlarge | litellm | 2000 | 1713 | 85.67 | 19024.77 | 45784.54 | n/a | n/a | - | - | - | n/a | - |

## Large prompts (64 KB requests, 60 ms mock, 1000 RPS)

| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US$ per 1M req | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | agentgateway | 1000 | 1000 | 100.00 | 61.40 | 62.41 | +0.48 | +0.65 | - | - | - | 0.058 | - |
| c8g.xlarge | agentrouter | 1000 | 1000 | 100.00 | 62.38 | 68.68 | +1.47 | +6.92 | - | - | - | 0.058 | config: tuned |
| c8g.xlarge | litellm | 1000 | 886 | 88.60 | 5633.40 | 18758.51 | n/a | n/a | - | - | - | n/a | - |

## Realistic (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)

The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over.

| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.xlarge | direct | 200 | 198 | 99.10 | 11 | 7 | 0 | 548.9 | 989.8 | 2720.5 | 4889.2 | 572 | - | - | - | - |
| c8g.xlarge | agentgateway | 200 | 198 | 98.95 | 13 | 8 | 0 | 567.8 | 991.7 | 2816.3 | 4900.6 | 577 | - | - | - | - |
| c8g.xlarge | agentrouter | 200 | 198 | 98.75 | 12 | 13 | 0 | 549.2 | 993.1 | 2719.8 | 4903.0 | 567 | - | - | - | config: tuned |
| c8g.xlarge | litellm | 200 | 198 | 99.10 | 12 | 6 | 0 | 5329.4 | 8621.1 | 9667.6 | 14244.1 | 1686 | - | - | - | - |

## Which LiteLLM code path served each scenario

Checked per run with a probe request: LiteLLM's Rust path adds an x-litellm-rust: true response header.

| Host | Scenario | Load | Path |
|---|---|---|---|
| c8g.xlarge | overhead | 500 | python |
| c8g.xlarge | overhead | 2000 | python |
| c8g.xlarge | realistic | 200 | python |
| c8g.xlarge | largeprompt | 1000 | python |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|
| c8g.xlarge | arm64 | 0.2076 | agentgateway | 2000 | 0.029 |
| c8g.xlarge | arm64 | 0.2076 | agentrouter | 2000 | 0.029 |
| c8g.xlarge | arm64 | 0.2076 | litellm | 500 | 0.115 |

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c8g.xlarge | 12 | - / - | 1 | none |

Mock LLM peak CPU across all runs: 0% of 1600% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
