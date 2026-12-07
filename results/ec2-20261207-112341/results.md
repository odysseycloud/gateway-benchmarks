# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261207-112341

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.8xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Realistic on the Anthropic Messages API (/v1/messages) (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)

The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over.

| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.2xlarge | direct | 1000 | 990 | 99.05 | 292 | 281 | 0 | 551.3 | 992.2 | 2735.7 | 4903.5 | 2785 | - | - | - | - |
| c8g.2xlarge | direct | 2000 | 1979 | 98.97 | 625 | 606 | 0 | 551.0 | 991.9 | 2739.1 | 4906.3 | 5553 | - | - | - | - |
| c8g.2xlarge | direct | 4000 | 3959 | 98.99 | 1226 | 1206 | 0 | 551.7 | 992.5 | 2765.1 | 4919.1 | 11235 | - | - | - | - |
| c8g.2xlarge | agentgateway | 1000 | 990 | 98.98 | 305 | 304 | 0 | 551.2 | 992.2 | 2729.1 | 4899.4 | 2776 | 132 | 138 | 377 | - |
| c8g.2xlarge | agentgateway | 2000 | 1980 | 98.98 | 615 | 605 | 0 | 552.6 | 992.3 | 2732.7 | 4897.6 | 5584 | 263 | 268 | 724 | - |
| c8g.2xlarge | agentgateway | 4000 | 3959 | 98.97 | 1207 | 1270 | 0 | 554.9 | 994.8 | 2757.4 | 4937.3 | 11419 | 535 | 563 | 1390 | - |
| c8g.2xlarge | bifrost | 1000 | 989 | 98.93 | 314 | 329 | 0 | 553.1 | 995.0 | 2721.3 | 4908.9 | 2812 | 370 | 384 | 1906 | - |
| c8g.2xlarge | bifrost | 2000 | 1980 | 98.99 | 579 | 629 | 0 | 4027.2 | 6885.6 | 6198.2 | 10470.7 | 16640 | 659 | 742 | 7453 | - |
| c8g.2xlarge | bifrost | 4000 | 1886 | 47.15 | 556 | 562 | 125715 | 14263.9 | 14967.6 | 16359.9 | 18693.0 | 30000 | 684 | 782 | 10473 | - |
| c8g.2xlarge | litellm | 1000 | 1000 | 100.00 | 0 | 0 | 0 | 556.2 | 1146.1 | 2754.2 | 4917.3 | 2829 | 237 | 243 | 10135 | - |
| c8g.2xlarge | litellm | 2000 | 2000 | 100.00 | 0 | 0 | 0 | 559.0 | 1005.4 | 2758.7 | 4918.9 | 5651 | 477 | 491 | 10596 | - |
| c8g.2xlarge | litellm | 4000 | 2470 | 61.74 | 0 | 0 | 91830 | 943.8 | 2292.4 | 11401.0 | 17116.3 | 30000 | 558 | 589 | 14297 | - |
| c8g.4xlarge | direct | 1000 | 990 | 98.97 | 310 | 309 | 0 | 550.3 | 991.9 | 2730.5 | 4902.0 | 2787 | - | - | - | - |
| c8g.4xlarge | direct | 2000 | 1980 | 99.02 | 585 | 594 | 0 | 554.5 | 991.8 | 2757.1 | 4904.9 | 5546 | - | - | - | - |
| c8g.4xlarge | direct | 4000 | 3960 | 99.01 | 1159 | 1213 | 0 | 551.7 | 992.8 | 2765.5 | 4909.5 | 11145 | - | - | - | - |
| c8g.4xlarge | bifrost | 1000 | 990 | 99.00 | 291 | 307 | 0 | 550.1 | 993.2 | 2711.0 | 4910.3 | 2765 | 425 | 438 | 1831 | - |
| c8g.4xlarge | bifrost | 2000 | 1980 | 98.99 | 617 | 590 | 0 | 3825.6 | 6494.6 | 5986.3 | 10075.0 | 15705 | 761 | 917 | 7734 | - |
| c8g.4xlarge | bifrost | 4000 | 1905 | 47.62 | 559 | 557 | 124605 | 14092.4 | 14596.6 | 16203.3 | 18472.8 | 30000 | 784 | 1052 | 11847 | - |
| c8g.4xlarge | litellm | 1000 | 1000 | 100.00 | 0 | 0 | 0 | 557.4 | 1532.2 | 2759.3 | 4917.1 | 2828 | 253 | 259 | 18480 | - |
| c8g.4xlarge | litellm | 2000 | 2000 | 100.00 | 0 | 0 | 0 | 555.3 | 1289.1 | 2740.3 | 4916.8 | 5602 | 508 | 521 | 18941 | - |
| c8g.4xlarge | litellm | 4000 | 4000 | 100.00 | 0 | 0 | 0 | 558.6 | 1044.5 | 2775.0 | 4929.9 | 11450 | 1000 | 1025 | 19878 | - |
| c8g.4xlarge | agentgateway | 1000 | 990 | 98.97 | 308 | 308 | 0 | 549.9 | 992.2 | 2719.6 | 4901.4 | 2793 | 134 | 138 | 391 | - |
| c8g.4xlarge | agentgateway | 2000 | 1980 | 99.02 | 587 | 594 | 0 | 550.8 | 992.5 | 2724.3 | 4898.0 | 5573 | 270 | 278 | 741 | - |
| c8g.4xlarge | agentgateway | 4000 | 3959 | 98.98 | 1243 | 1216 | 0 | 554.1 | 993.6 | 2757.9 | 4938.1 | 11375 | 543 | 556 | 1442 | - |

## Which LiteLLM code path served each scenario

Checked per run with a probe request: an x-litellm-rust: true response header means Rust answered (LiteLLM's Rust front door, LITELLM_RUST_FIRST, >= 1.112.0).
No header is not proof of pure Python: from 1.111, /v1/messages to an Anthropic model always makes the model call in LiteLLM's in-process Rust core, which does not set the header on Messages responses. OpenAI-format routes are Python.

| Host | Scenario | Load | Path |
|---|---|---|---|
| c8g.2xlarge | realisticanthropic | 1000 | rust-gateway |
| c8g.2xlarge | realisticanthropic | 2000 | rust-gateway |
| c8g.2xlarge | realisticanthropic | 4000 | rust-gateway |
| c8g.4xlarge | realisticanthropic | 1000 | rust-gateway |
| c8g.4xlarge | realisticanthropic | 2000 | rust-gateway |
| c8g.4xlarge | realisticanthropic | 4000 | rust-gateway |

## Repeatability (headline tests run 3 times)

Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets.

| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |
|---|---|---|---|---|---|---|---|---|
| c8g.2xlarge | direct | realisticanthropic | 4000 | 3 | 3960 (3958-3962) | 2758.61 (2741.94-2768.81) | 4926.94 (4918.57-4943.09) | 98.99 (98.95-99.04) |
| c8g.2xlarge | agentgateway | realisticanthropic | 4000 | 3 | 3960 (3959-3961) | 2758.21 (2754.91-2762.30) | 4934.02 (4930.43-4937.31) | 98.99 (98.97-99.01) |
| c8g.2xlarge | bifrost | realisticanthropic | 4000 | 3 | 1880 (1873-1886) | 16376.97 (16359.89-16404.10) | 18705.97 (18693.01-18729.67) | 47.00 (46.83-47.15) |
| c8g.2xlarge | litellm | realisticanthropic | 4000 | 3 | 1660 (0-2509) | 7538.50 (0.00-11400.96) | 11336.11 (0.00-17116.26) | 41.49 (0.00-62.73) |
| c8g.4xlarge | direct | realisticanthropic | 4000 | 3 | 3960 (3960-3961) | 2765.37 (2759.78-2770.87) | 4918.57 (4909.49-4924.95) | 99.01 (99.00-99.03) |
| c8g.4xlarge | bifrost | realisticanthropic | 4000 | 3 | 1907 (1905-1910) | 16184.85 (16147.70-16203.54) | 18462.13 (18439.38-18474.23) | 47.67 (47.62-47.76) |
| c8g.4xlarge | litellm | realisticanthropic | 4000 | 3 | 4000 (4000-4000) | 2773.85 (2773.03-2774.99) | 4932.31 (4929.92-4936.75) | 100.00 (100.00-100.00) |
| c8g.4xlarge | agentgateway | realisticanthropic | 4000 | 3 | 3959 (3959-3960) | 2755.13 (2742.40-2765.09) | 4934.10 (4927.21-4938.14) | 98.99 (98.98-98.99) |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c8g.2xlarge | 15 | 50 / 114 | 2 | litellm realisticanthropic 4000 r2 (oom) |
| c8g.4xlarge | 15 | 84 / 192 | 0 | none |

Mock LLM peak CPU across all runs: 616% of 3200% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
