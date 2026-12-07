# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261207-185731

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.8xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Realistic (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)

The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over.

| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.4xlarge | direct | 6000 | 5939 | 98.99 | 1823 | 1825 | 0 | 553.5 | 994.4 | 2804.0 | 5011.8 | 17214 | - | - | - | - |
| c8g.4xlarge | direct | 8000 | 7919 | 98.99 | 2414 | 2430 | 0 | 555.8 | 997.4 | 2842.8 | 5090.1 | 23446 | - | - | - | - |
| c8g.4xlarge | agentrouter | 6000 | 5581 | 93.02 | 1729 | 3039 | 20363 | 1480.9 | 16507.8 | 4192.5 | 18861.2 | 30000 | 1580 | 1643 | 7183 | config: extproc |
| c8g.4xlarge | agentrouter | 8000 | 5486 | 68.58 | 1614 | 3573 | 145653 | 1486.2 | 16947.2 | 4297.2 | 18851.9 | 30000 | 1578 | 1680 | 7761 | config: extproc |

## Repeatability (headline tests run 3 times)

Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets.

| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |
|---|---|---|---|---|---|---|---|---|
| c8g.4xlarge | direct | realistic | 8000 | 3 | 7920 (7919-7921) | 2839.20 (2837.11-2842.77) | 5088.98 (5077.43-5099.38) | 99.00 (98.99-99.01) |
| c8g.4xlarge | agentrouter | realistic | 8000 | 3 | 5503 (5453-5569) | 4148.93 (4059.36-4297.25) | 19644.69 (18851.92-20043.63) | 68.78 (68.16-69.61) |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c8g.4xlarge | 4 | 14 / 14 | 3 | none |

Mock LLM peak CPU across all runs: 1122% of 3200% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
