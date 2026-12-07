# Scaling runs (7 Dec 2026), Graviton4 c8g.2xlarge (8 vCPU) and c8g.4xlarge (16 vCPU)

Chart 11 (`11-streaming-by-size.png`, from `tools/make_scaling_chart.py`) and the "With more CPU and memory" section of the article.

| Folder | What it is |
|---|---|
| `ec2-20261207-094540/` | Fixed rate 5,000 / 10,000 / 20,000 req/s and Lin's method, all gateways, memory 1.5 GB per vCPU. Agent Router rows here used the default 1,024 limit: use `ec2-20261207-112242/` for Agent Router |
| `ec2-20261207-094736/` | The same on `/v1/messages` with LiteLLM's Rust gateway |
| `ec2-20261207-112242/` | Agent Router fixed rate with its extproc limit raised |
| `ec2-20261207-112248/` | Streaming 1,000 / 2,000 / 4,000 req/s, all gateways, memory 1.75 GB per vCPU, Bifrost on its published settings |
| `ec2-20261207-112341/` | The same on `/v1/messages` with LiteLLM's Rust gateway |
| `ec2-20261207-180848/` | Bifrost streaming 2,000 / 4,000 with concurrency, queue and pool raised to 40,000 / 80,000 / 40,000 (`bifrost/data-highconc`): no change |
| `ec2-20261207-181350/` | Streaming 6,000 / 8,000 on 16 vCPU: agentgateway and Bifrost. Its Agent Router rows are invalid (config fell back to the default limit at startup) |
| `ec2-20261207-185731/` | Agent Router streaming 6,000 / 8,000 on 16 vCPU with its extproc limit raised (re-run) |
| `ec2-20261207-181356/` | Streaming 6,000 / 8,000 on 16 vCPU on `/v1/messages`: agentgateway and LiteLLM's Rust gateway |

On these sizes Lin's method is limited by the load generator (32 connections), so it is not used for scaling.
