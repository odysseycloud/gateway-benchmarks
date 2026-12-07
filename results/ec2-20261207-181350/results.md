# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261207-181350

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.8xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Realistic (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)

The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over.

| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.4xlarge | direct | 6000 | 5940 | 99.00 | 1822 | 1771 | 0 | 555.0 | 995.0 | 2812.8 | 5050.5 | 17060 | - | - | - | - |
| c8g.4xlarge | direct | 8000 | 7920 | 99.00 | 2397 | 2395 | 0 | 556.7 | 997.6 | 2851.0 | 5076.2 | 23583 | - | - | - | - |
| c8g.4xlarge | agentgateway | 6000 | 5940 | 99.01 | 1785 | 1795 | 0 | 556.4 | 995.6 | 2794.5 | 4929.2 | 17536 | 842 | 873 | 2127 | - |
| c8g.4xlarge | agentgateway | 8000 | 7922 | 99.03 | 2323 | 2344 | 0 | 559.2 | 999.9 | 2840.3 | 5043.4 | 23567 | 1120 | 1222 | 2790 | - |
| c8g.4xlarge | agentrouter | 6000 | 372 | 6.21 | 107 | 337550 | 0 | 558.7 | 992.2 | 2756.0 | 4891.2 | 3828 | 572 | 644 | 581 | config: tuned-fallback |
| c8g.4xlarge | agentrouter | 8000 | 373 | 4.66 | 102 | 457529 | 0 | 555.0 | 993.0 | 2739.6 | 4893.0 | 5290 | 628 | 680 | 614 | config: tuned-fallback |
| c8g.4xlarge | bifrost | 6000 | 1824 | 30.40 | 571 | 539 | 249435 | 14121.3 | 14597.9 | 16304.4 | 18478.4 | 30000 | 794 | 1129 | 14315 | - |
| c8g.4xlarge | bifrost | 8000 | 1827 | 22.84 | 577 | 563 | 369225 | 14080.9 | 14570.6 | 16241.5 | 18442.5 | 30000 | 792 | 1213 | 14792 | - |

## Repeatability (headline tests run 3 times)

Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets.

| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |
|---|---|---|---|---|---|---|---|---|
| c8g.4xlarge | direct | realistic | 8000 | 3 | 7920 (7920-7920) | 2847.11 (2845.12-2851.05) | 5078.22 (5058.37-5100.11) | 99.00 (99.00-99.00) |
| c8g.4xlarge | agentgateway | realistic | 8000 | 3 | 7920 (7918-7922) | 2844.02 (2840.34-2850.56) | 5048.83 (5016.82-5086.26) | 99.00 (98.98-99.03) |
| c8g.4xlarge | agentrouter | realistic | 8000 | 3 | 375 (373-376) | 2715.91 (2698.96-2739.61) | 4893.76 (4892.99-4894.16) | 4.69 (4.66-4.70) |
| c8g.4xlarge | bifrost | realistic | 8000 | 3 | 1824 (1820-1827) | 16288.34 (16241.54-16337.97) | 18471.34 (18442.54-18513.98) | 22.80 (22.76-22.84) |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c8g.4xlarge | 12 | 49 / 88 | 7 | none |

Mock LLM peak CPU across all runs: 1170% of 3200% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
