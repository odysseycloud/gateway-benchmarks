# Gateway benchmark on EC2 (ap-southeast-2, ap-southeast-2a) 20261207-180848

Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate c7g.8xlarge in the same AZ.
Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway).
CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/.

## Realistic (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)

The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over.

| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.2xlarge | direct | 2000 | 1980 | 98.99 | 623 | 589 | 0 | 551.9 | 991.9 | 2744.4 | 4906.9 | 5543 | - | - | - | - |
| c8g.2xlarge | direct | 4000 | 3959 | 98.98 | 1244 | 1212 | 0 | 550.2 | 992.9 | 2760.4 | 4937.3 | 11220 | - | - | - | - |
| c8g.2xlarge | bifrost | 2000 | 1980 | 99.03 | 624 | 546 | 0 | 4043.9 | 6920.1 | 6228.2 | 10483.7 | 16615 | 667 | 760 | 8911 | - |
| c8g.2xlarge | bifrost | 4000 | 1849 | 46.23 | 586 | 584 | 127876 | 14585.9 | 15391.8 | 16648.2 | 19008.0 | 30000 | 726 | 797 | 11207 | - |
| c8g.4xlarge | direct | 2000 | 1979 | 98.93 | 640 | 643 | 0 | 551.2 | 992.1 | 2741.0 | 4908.9 | 5618 | - | - | - | - |
| c8g.4xlarge | direct | 4000 | 3960 | 99.00 | 1218 | 1190 | 0 | 551.6 | 993.0 | 2767.5 | 4945.6 | 11156 | - | - | - | - |
| c8g.4xlarge | bifrost | 2000 | 1981 | 99.03 | 555 | 614 | 0 | 3835.0 | 6524.8 | 6017.9 | 10108.8 | 15788 | 781 | 988 | 9105 | - |
| c8g.4xlarge | bifrost | 4000 | 1906 | 47.64 | 548 | 575 | 124543 | 14087.7 | 14586.8 | 16191.5 | 18468.6 | 30000 | 796 | 1154 | 14556 | - |

## Realistic on the Anthropic Messages API (/v1/messages) (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)

The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over.

| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| c8g.2xlarge | direct | 2000 | 1981 | 99.04 | 608 | 541 | 0 | 552.6 | 992.4 | 2748.0 | 4908.2 | 5560 | - | - | - | - |
| c8g.2xlarge | direct | 4000 | 3960 | 98.99 | 1172 | 1255 | 0 | 552.4 | 992.9 | 2770.2 | 4923.1 | 11227 | - | - | - | - |
| c8g.2xlarge | bifrost | 2000 | 1980 | 99.02 | 589 | 591 | 0 | 4117.1 | 7076.7 | 6307.5 | 10638.7 | 16785 | 671 | 755 | 8884 | - |
| c8g.2xlarge | bifrost | 4000 | 1843 | 46.07 | 573 | 562 | 128289 | 14631.1 | 15514.9 | 16701.2 | 19128.3 | 30000 | 732 | 818 | 11137 | - |
| c8g.4xlarge | direct | 2000 | 1980 | 99.02 | 586 | 592 | 0 | 550.0 | 992.0 | 2735.5 | 4906.4 | 5526 | - | - | - | - |
| c8g.4xlarge | direct | 4000 | 3960 | 99.01 | 1197 | 1185 | 0 | 551.8 | 992.5 | 2760.1 | 4910.2 | 11122 | - | - | - | - |
| c8g.4xlarge | bifrost | 2000 | 1980 | 98.99 | 659 | 551 | 0 | 3715.6 | 6401.3 | 5913.3 | 9967.5 | 15536 | 781 | 966 | 8854 | - |
| c8g.4xlarge | bifrost | 4000 | 1907 | 47.68 | 517 | 538 | 124510 | 14096.8 | 14603.4 | 16204.3 | 18484.0 | 30000 | 795 | 1128 | 14917 | - |

## Repeatability (headline tests run 3 times)

Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets.

| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |
|---|---|---|---|---|---|---|---|---|
| c8g.2xlarge | direct | realistic | 4000 | 3 | 3959 (3959-3960) | 2767.96 (2760.45-2774.35) | 4934.79 (4932.93-4937.30) | 98.99 (98.98-99.00) |
| c8g.2xlarge | bifrost | realistic | 4000 | 3 | 1849 (1843-1855) | 16662.85 (16648.18-16691.18) | 19055.94 (19007.99-19105.61) | 46.22 (46.08-46.36) |
| c8g.2xlarge | direct | realisticanthropic | 4000 | 3 | 3960 (3960-3961) | 2766.78 (2754.91-2775.24) | 4926.57 (4923.06-4931.86) | 99.00 (98.99-99.02) |
| c8g.2xlarge | bifrost | realisticanthropic | 4000 | 3 | 1843 (1838-1849) | 16691.57 (16679.39-16701.22) | 19098.67 (19060.77-19128.34) | 46.09 (45.96-46.23) |
| c8g.4xlarge | direct | realistic | 4000 | 3 | 3960 (3959-3961) | 2766.15 (2759.90-2771.05) | 4938.21 (4930.17-4945.61) | 99.00 (98.98-99.02) |
| c8g.4xlarge | bifrost | realistic | 4000 | 3 | 1906 (1901-1912) | 16184.95 (16144.52-16218.83) | 18459.57 (18429.84-18480.23) | 47.66 (47.53-47.80) |
| c8g.4xlarge | direct | realisticanthropic | 4000 | 3 | 3960 (3960-3961) | 2762.65 (2760.07-2765.21) | 4914.35 (4910.23-4918.18) | 99.01 (98.99-99.03) |
| c8g.4xlarge | bifrost | realisticanthropic | 4000 | 3 | 1904 (1902-1907) | 16213.97 (16204.33-16223.32) | 18490.33 (18484.02-18500.32) | 47.61 (47.56-47.68) |

## Highest clean overhead rate per gateway and host (success >= 99.9%)

| Host | Arch | $/hr | Gateway | Max clean RPS tested | US$ per 1M req at that rate |
|---|---|---|---|---|---|

## Test hygiene

Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test.

| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |
|---|---|---|---|---|
| c8g.2xlarge | 8 | 12 / 20 | 0 | none |
| c8g.4xlarge | 8 | 36 / 44 | 0 | none |

Mock LLM peak CPU across all runs: 636% of 3200% available (shows whether the mock was ever the bottleneck).

Cost per 1M requests = instance $/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices.
