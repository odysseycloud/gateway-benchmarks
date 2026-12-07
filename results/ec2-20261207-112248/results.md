# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261207-112248

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.8xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Realistic (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)

The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over.

| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.2xlarge | direct | 1000 | 991 | 99.06 | 259 | 308 | 0 | 552.0 | 991.5 | 2737.9 | 4900.3 | 2793 | - | - | - | - |
| c8g.2xlarge | direct | 2000 | 1980 | 99.03 | 565 | 605 | 0 | 552.1 | 992.0 | 2743.7 | 4906.7 | 5571 | - | - | - | - |
| c8g.2xlarge | direct | 4000 | 3959 | 98.98 | 1220 | 1220 | 0 | 552.2 | 992.5 | 2765.6 | 4927.8 | 11187 | - | - | - | - |
| c8g.2xlarge | agentgateway | 1000 | 991 | 99.08 | 263 | 287 | 0 | 549.9 | 992.4 | 2717.2 | 4902.1 | 2766 | 146 | 150 | 368 | - |
| c8g.2xlarge | agentgateway | 2000 | 1980 | 99.01 | 594 | 596 | 0 | 552.7 | 992.0 | 2734.2 | 4894.6 | 5541 | 291 | 298 | 709 | - |
| c8g.2xlarge | agentgateway | 4000 | 3960 | 99.01 | 1169 | 1209 | 0 | 553.1 | 994.8 | 2740.0 | 4918.6 | 11389 | 570 | 588 | 1359 | - |
| c8g.2xlarge | bifrost | 1000 | 991 | 99.06 | 279 | 282 | 0 | 555.2 | 997.0 | 2728.2 | 4909.3 | 2835 | 414 | 449 | 1999 | - |
| c8g.2xlarge | bifrost | 2000 | 1979 | 98.96 | 590 | 660 | 0 | 4202.2 | 7251.7 | 6369.9 | 10771.7 | 17291 | 708 | 778 | 8019 | - |
| c8g.2xlarge | bifrost | 4000 | 1857 | 46.42 | 575 | 553 | 127464 | 14512.0 | 15386.8 | 16612.0 | 19008.0 | 30000 | 737 | 803 | 10597 | - |
| c8g.2xlarge | agentrouter | 1000 | 991 | 99.06 | 271 | 293 | 0 | 554.4 | 995.0 | 2735.7 | 4902.9 | 2780 | 537 | 550 | 865 | config: extproc |
| c8g.2xlarge | agentrouter | 2000 | 1981 | 99.03 | 565 | 604 | 0 | 681.0 | 1274.5 | 2851.8 | 5044.4 | 5880 | 786 | 806 | 1654 | config: extproc |
| c8g.2xlarge | agentrouter | 4000 | 3445 | 86.13 | 1064 | 19686 | 12531 | 4111.7 | 23908.9 | 6009.1 | 25628.5 | 30000 | 792 | 826 | 6068 | config: extproc |
| c8g.2xlarge | litellm | 1000 | 121 | 12.07 | 34 | 25 | 52697 | 25971.8 | 56117.6 | 47380.1 | 59378.8 | 30000 | 733 | 752 | 11568 | - |
| c8g.2xlarge | litellm | 2000 | 180 | 8.98 | 58 | 69 | 109096 | 28245.5 | 55662.6 | 49526.5 | 59065.0 | 30000 | 733 | 751 | 11421 | - |
| c8g.2xlarge | litellm | 4000 | 161 | 4.03 | 38 | 47 | 230235 | 27228.1 | 57649.7 | 49324.0 | 59688.9 | 30000 | 733 | 757 | 11403 | - |
| c8g.4xlarge | direct | 1000 | 990 | 99.05 | 281 | 290 | 0 | 553.5 | 992.0 | 2745.1 | 4902.6 | 2807 | - | - | - | - |
| c8g.4xlarge | direct | 2000 | 1980 | 98.98 | 599 | 625 | 0 | 550.4 | 991.5 | 2735.8 | 4904.6 | 5574 | - | - | - | - |
| c8g.4xlarge | direct | 4000 | 3960 | 99.00 | 1171 | 1225 | 0 | 549.4 | 992.3 | 2747.5 | 4921.1 | 11223 | - | - | - | - |
| c8g.4xlarge | bifrost | 1000 | 990 | 99.03 | 298 | 281 | 0 | 554.8 | 992.0 | 2746.9 | 4898.9 | 2809 | 408 | 450 | 1965 | - |
| c8g.4xlarge | bifrost | 2000 | 1980 | 98.99 | 593 | 622 | 0 | 3755.2 | 6365.2 | 5911.1 | 9938.7 | 15443 | 741 | 892 | 7557 | - |
| c8g.4xlarge | bifrost | 4000 | 1908 | 47.71 | 588 | 579 | 124335 | 14059.3 | 14564.6 | 16167.8 | 18447.3 | 30000 | 759 | 1020 | 12336 | - |
| c8g.4xlarge | agentrouter | 1000 | 990 | 99.01 | 299 | 295 | 0 | 550.1 | 992.5 | 2721.4 | 4900.5 | 2782 | 600 | 616 | 914 | config: extproc |
| c8g.4xlarge | agentrouter | 2000 | 1980 | 98.98 | 625 | 603 | 0 | 552.8 | 994.1 | 2729.2 | 4903.5 | 5541 | 1038 | 1056 | 1579 | config: extproc |
| c8g.4xlarge | agentrouter | 4000 | 3960 | 98.99 | 1235 | 1191 | 0 | 599.6 | 1088.2 | 2793.2 | 4948.6 | 11515 | 1483 | 1510 | 3376 | config: extproc |
| c8g.4xlarge | litellm | 1000 | 425 | 42.50 | 133 | 119 | 34250 | 14790.7 | 53932.8 | 42958.3 | 59774.6 | 30000 | 1489 | 1522 | 22744 | - |
| c8g.4xlarge | litellm | 2000 | 272 | 13.58 | 80 | 74 | 103549 | 13153.5 | 55282.3 | 36863.0 | 58363.9 | 30000 | 1489 | 1525 | 22636 | - |
| c8g.4xlarge | litellm | 4000 | 330 | 8.25 | 109 | 95 | 219990 | 13936.7 | 38911.7 | 34482.7 | 52364.3 | 30000 | 1491 | 1545 | 22447 | - |
| c8g.4xlarge | agentgateway | 1000 | 990 | 99.03 | 283 | 300 | 0 | 550.8 | 991.9 | 2723.9 | 4897.8 | 2799 | 134 | 139 | 384 | - |
| c8g.4xlarge | agentgateway | 2000 | 1980 | 99.00 | 612 | 591 | 0 | 551.1 | 991.7 | 2724.7 | 4892.3 | 5545 | 270 | 277 | 732 | - |
| c8g.4xlarge | agentgateway | 4000 | 3959 | 98.99 | 1197 | 1237 | 0 | 552.4 | 992.9 | 2752.7 | 4914.1 | 11179 | 543 | 552 | 1408 | - |

## Which LiteLLM code path served each scenario

Checked per run with a probe request: an x-litellm-rust: true response header means Rust answered (LiteLLM's Rust front door, LITELLM_RUST_FIRST, >= 1.112.0).
No header is not proof of pure Python: from 1.111, /v1/messages to an Anthropic model always makes the model call in LiteLLM's in-process Rust core, which does not set the header on Messages responses. OpenAI-format routes are Python.

| Host | Scenario | Load | Path |
|---|---|---|---|
| c8g.2xlarge | realistic | 1000 | python-server |
| c8g.2xlarge | realistic | 2000 | python-server |
| c8g.2xlarge | realistic | 4000 | python-server |
| c8g.4xlarge | realistic | 1000 | python-server |
| c8g.4xlarge | realistic | 2000 | python-server |
| c8g.4xlarge | realistic | 4000 | python-server |

## Repeatability (headline tests run 3 times)

Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets.

| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |
|---|---|---|---|---|---|---|---|---|
| c8g.2xlarge | direct | realistic | 4000 | 3 | 3959 (3959-3960) | 2758.43 (2754.00-2765.56) | 4930.95 (4927.78-4935.05) | 98.98 (98.98-98.99) |
| c8g.2xlarge | agentgateway | realistic | 4000 | 3 | 3960 (3960-3961) | 2748.01 (2739.96-2761.01) | 4916.73 (4915.65-4918.57) | 99.01 (98.99-99.04) |
| c8g.2xlarge | bifrost | realistic | 4000 | 3 | 1860 (1857-1863) | 16555.82 (16520.17-16611.97) | 18948.10 (18914.36-19007.98) | 46.49 (46.42-46.57) |
| c8g.2xlarge | agentrouter | realistic | 4000 | 3 | 3492 (3445-3586) | 6053.99 (6009.07-6138.46) | 27114.41 (24883.31-30831.45) | 87.30 (86.13-89.64) |
| c8g.2xlarge | litellm | realistic | 4000 | 3 | 175 (161-195) | 49285.38 (48718.62-49813.55) | 58874.69 (58259.81-59688.90) | 4.39 (4.03-4.89) |
| c8g.4xlarge | direct | realistic | 4000 | 3 | 3960 (3960-3961) | 2755.56 (2747.46-2760.43) | 4926.49 (4921.13-4934.59) | 99.01 (99.00-99.03) |
| c8g.4xlarge | bifrost | realistic | 4000 | 3 | 1905 (1899-1908) | 16182.37 (16167.82-16194.43) | 18451.59 (18447.31-18459.54) | 47.62 (47.47-47.71) |
| c8g.4xlarge | agentrouter | realistic | 4000 | 3 | 3960 (3960-3960) | 2787.55 (2783.17-2793.21) | 4950.62 (4948.38-4954.86) | 99.00 (98.99-99.01) |
| c8g.4xlarge | litellm | realistic | 4000 | 3 | 336 (330-341) | 36659.11 (34482.65-38086.45) | 56576.77 (52364.31-59174.68) | 8.40 (8.25-8.52) |
| c8g.4xlarge | agentgateway | realistic | 4000 | 3 | 3960 (3959-3962) | 2744.69 (2738.75-2752.70) | 4915.35 (4914.02-4917.88) | 99.00 (98.98-99.04) |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c8g.2xlarge | 20 | 9 / 114 | 6 | none |
| c8g.4xlarge | 20 | 12 / 122 | 6 | none |

Mock LLM peak CPU across all runs: 609% of 3200% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
