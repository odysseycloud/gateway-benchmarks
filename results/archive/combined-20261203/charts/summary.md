# Summary for combined-20261203 (charts use c8g.xlarge)

## Max throughput, Graviton4 c8g.xlarge

- agentgateway: 32,648 req/s
- Bifrost: 10,616 req/s
- Agent Router: 7,098 req/s
- LiteLLM (Python path): 443 req/s

## Yearly gateway resource cost (US$, HA, Graviton4 pod pricing)

| Gateway | 500 req/s | 2,000 req/s | 5,000 req/s | 20,000 req/s | Basis |
|---|---|---|---|---|---|
| agentgateway | $62 (0.2 vCPU, 3 replicas) | $240 (0.6 vCPU, 3 replicas) | $603 (1.6 vCPU, 3 replicas) | $2,365 (6.4 vCPU, 6 replicas) | measured at 5,000 req/s |
| Bifrost | $264 (0.4 vCPU, 3 replicas) | $770 (1.8 vCPU, 3 replicas) | $1,819 (4.4 vCPU, 3 replicas) | $6,813 (17.7 vCPU, 6 replicas) | measured at 5,000 req/s |
| Agent Router | $259 (0.6 vCPU, 3 replicas) | $958 (2.6 vCPU, 3 replicas) | $2,345 (6.4 vCPU, 3 replicas) | $9,325 (25.5 vCPU, 9 replicas) | measured at 5,000 req/s |
| LiteLLM (Python path) | $3,684 (7.8 vCPU, 3 replicas) | $13,839 (31.0 vCPU, 9 replicas) | $35,046 (77.6 vCPU, 24 replicas) | $137,488 (310.3 vCPU, 87 replicas) | from saturation (442 req/s max) |

Model: vCPU = CPU-seconds per request x req/s x 1.3 headroom x 3/2 (one zone down); replicas = a multiple of 3 (one per zone), at least vCPU / 4 and req/s x 3/2 / highest clean rate one replica sustained; memory = replicas x peak memory measured at the per-replica load with one zone down x 1.3.

## Status of every gateway test on c8g.xlarge

| Scenario | Load | agentgateway | Bifrost | Agent Router | LiteLLM (Python path) |
|---|---|---|---|---|---|
| lin | max | ok | ok | ok | ok |
| lin | 3000 | ok | ok | ok | ok |
| overhead | 500 | ok | ok | ok | too slow (p99 29.1 s) |
| overhead | 2000 | ok | ok | ok | failed (29% success) |
| overhead | 5000 | ok | ok | ok | failed (7% success) |
| realistic | 200 | ok | ok | ok | not run |
| realistic | 500 | ok | ok | failed (75% success) | failed (15% success) |
| realistic | 1000 | ok | ok | failed (37% success) | failed (8% success) |
| realistic | 2000 | ok | crashed (out of memory) | failed (19% success) | failed (4% success) |
| largeprompt | 1000 | not run | ok | ok | failed (66% success) |
| anthropic | 2000 | ok | ok | not run | failed (31% success) |
