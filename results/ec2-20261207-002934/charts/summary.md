# Summary for ec2-20261207-002934 (charts use c8g.xlarge)

## Max throughput, Graviton4 c8g.xlarge

- agentgateway: 30,755 req/s
- Bifrost: 10,648 req/s
- Agent Router: 7,236 req/s
- LiteLLM (Python path): 333 req/s

## Yearly gateway resource cost (US$, HA, Graviton4 pod pricing)

| Gateway | 500 req/s | 2,000 req/s | 5,000 req/s | 20,000 req/s | Basis |
|---|---|---|---|---|---|
| agentgateway | $66 (0.2 vCPU, 3 replicas) | $255 (0.7 vCPU, 3 replicas) | $638 (1.7 vCPU, 3 replicas) | $2,499 (6.8 vCPU, 6 replicas) | measured at 5,000 req/s |
| Bifrost | $261 (0.5 vCPU, 3 replicas) | $782 (1.8 vCPU, 3 replicas) | $1,880 (4.5 vCPU, 3 replicas) | $7,010 (18.1 vCPU, 6 replicas) | measured at 5,000 req/s |
| Agent Router | $261 (0.6 vCPU, 3 replicas) | $965 (2.6 vCPU, 3 replicas) | $2,360 (6.4 vCPU, 3 replicas) | $9,375 (25.6 vCPU, 9 replicas) | measured at 5,000 req/s |
| LiteLLM (Python path) | $4,624 (10.2 vCPU, 3 replicas) | $18,496 (40.7 vCPU, 12 replicas) | $46,239 (101.9 vCPU, 30 replicas) | $183,991 (407.5 vCPU, 117 replicas) | from saturation (327 req/s max) |

Model: vCPU = CPU-seconds per request x req/s x 1.3 headroom x 3/2 (one zone down); replicas = a multiple of 3 (one per zone), at least vCPU / 4 and req/s x 3/2 / highest clean rate one replica sustained; memory = replicas x peak memory measured at the per-replica load with one zone down x 1.3.

## Status of every gateway test on c8g.xlarge

| Scenario | Load | agentgateway | Bifrost | Agent Router | LiteLLM (Python path) |
|---|---|---|---|---|---|
| lin | max | ok | ok | ok | ok |
| lin | 3000 | ok | ok | ok | ok |
| overhead | 500 | ok | ok | ok | failed (89% success) |
| overhead | 2000 | ok | ok | ok | failed (15% success) |
| overhead | 5000 | ok | ok | ok | failed (6% success) |
| realistic | 200 | ok | ok | ok | crashed (out of memory) |
| realistic | 500 | ok | ok | ok | crashed (out of memory) |
| realistic | 1000 | ok | ok | ok | crashed (out of memory) |
| realistic | 2000 | ok | crashed (out of memory) | failed (93% success) | crashed (out of memory) |
| largeprompt | 1000 | ok | ok | ok | failed (51% success) |
| anthropic | 2000 | ok | ok | not run | failed (18% success) |
