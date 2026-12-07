# AI gateway benchmarks: agentgateway, Bifrost, Agent Router, LiteLLM

**Results and write-up:** [AI gateway benchmark 2026: agentgateway vs Bifrost vs LiteLLM vs Agent Router](https://odysseycloud.io/blog/ai-gateway-benchmark-2026/) (charts, cost model and what we got wrong the first time).

This kit puts four open-source AI gateways in front of the same mock LLM (OpenAI and Anthropic formats, normal and streaming). The mock's latency is fixed or drawn from a known range, so differences in the results come from the gateways. It runs locally (Docker / Colima) or on EC2 (Graviton and Intel side by side) and writes a results table, raw TSV, per-second CPU/memory and latency histograms.

Gateways tested: **agentgateway** (Rust, Linux Foundation), **Bifrost** (Go, Maxim AI), **Agent Router** (formerly Envoy AI Gateway; Envoy + Go), **LiteLLM** (Python, with a Rust path for some routes). All are tested in their open-source form.

## Run it

```bash
# Colima defaults to 2 CPU. The 5000 RPS phase needs room:
colima stop && colima start --cpu 10 --memory 12

cd ~/gitRepos/gateway-benchmarks
./run.sh smoke       # bring up the stack and check every gateway answers (normal + streaming)
./run.sh             # "published" test, about 10 min (see below); writes results/published-<ts>.md
./run.sh sweep       # closed-loop concurrency sweep for max throughput and tail latency
./run.sh down        # tear down
```

### The "published" test

This copies the method behind Bifrost's public benchmark against LiteLLM, so you can put your numbers next to theirs:

- a mock OpenAI upstream with **60 ms** latency
- **fixed request rate** (open loop, like Vegeta), so a slow gateway builds a queue rather than quietly lowering the load
- **sustained** runs: 60 s measured after a 10 s warm-up
- **phase 1:** 500 RPS with each gateway capped at 2 vCPU (like a t3.medium)
- **phase 2:** 5000 RPS with each gateway capped at 4 vCPU (like a t3.xlarge)
- three gateways: agentgateway, Bifrost and LiteLLM. The direct-to-mock baseline runs in every phase.

For each gateway it reports success %, achieved RPS, mean/p50/p99/max latency, **overhead in µs** (gateway minus direct), peak memory and average CPU.

Bifrost's headline "11 µs" counts internal processing only, with HTTP handling and JSON marshalling left out. This kit measures the end-to-end overhead a caller feels, so all three gateways will show higher numbers than that. The comparison between them is what matters.

You can change these settings with environment variables:

| Var | Default | Meaning |
|---|---|---|
| `GATEWAYS` | `agentgateway bifrost agentrouter litellm` | which gateways to test |
| `RATES` | `500:2 1500:4` (use `500:2 5000:4` on EC2) | `rps:vCPU` per phase (published mode) |
| `DURATION` / `WARMUP` | `60s` / `10s` | measured window and warm-up |
| `CONCURRENCY` / `STREAM_CONC` | `10 50 200` / `50` | sweep mode |
| `LATENCY_MS` | `60` | mock upstream latency |
| `GW_MEM` | `4g` | memory limit for each gateway |
| `LITELLM_WORKERS` | `4` | LiteLLM worker processes |
| `AGW_IMAGE` / `BIFROST_IMAGE` / `AR_IMAGE` / `LITELLM_IMAGE` | the versions we tested, pinned by digest (see `docker-compose.yml`) | test another version |

Examples: `GATEWAYS="agentgateway bifrost" ./run.sh` skips LiteLLM. `RATES="1000:2 10000:4" ./run.sh` pushes harder.

### Reading the numbers

- Overhead differences under about 50 µs are within laptop noise. A small negative overhead just means noise. Run it twice.
- The figures that separate gateways are **success %** and **p99** in the 5000 RPS phase, plus **peak memory**.
- On a Mac, Docker runs inside the Colima VM, so the absolute numbers are a laptop's. For figures you'd quote to a client, run the same kit on a c7i.2xlarge or in a kind/EKS cluster.

## On EC2: Graviton vs Intel, five scenarios

**Do a quick smoke run first** (one host, short tests, about 25 minutes, under US$1). It checks every gateway, the samplers, the Agent Router config and the report end to end:

```bash
QUICK=1 AWS_PROFILE=<your-profile> ./ec2/benchmark-ec2.sh
```

`ec2/benchmark-ec2.sh` runs everything on real hardware. For each instance type it creates a **pair**: a gateway host and a dedicated load generator (c7g.4xlarge, which runs the mock LLM, our load generator and fortio). The pairs run **in parallel**.

```bash
AWS_PROFILE=<your-profile> ./ec2/benchmark-ec2.sh
AWS_PROFILE=<your-profile> ./ec2/benchmark-ec2.sh cleanup <run-name>   # delete one run's leftovers
```

| Scenario | What it tests |
|---|---|
| `lin` | **Lin Sun's method**, so her charts and ours line up: fortio, 32 connections, instant mock, 1 KB request and response. Max throughput for 3 s, then 3000 QPS for 30 s. |
| `overhead` | Fixed 500 / 2000 / 5000 RPS, 60 ms mock, 1 KB, non-streaming. Comparable with vendor benchmarks. |
| `realistic` | Streaming, 0.5 to 5 s responses (20% before the first token), 8 KB prompts, 2 KB answers in 50 chunks, **1% injected 429/500 errors**, at 200 / 500 / 1000 / 2000 RPS. At 2000 RPS that is about 5,500 streams open at once through one 4-vCPU gateway. |
| `largeprompt` | 64 KB prompts at 1000 RPS |
| `anthropic` | Anthropic Messages API (`/v1/messages`) at 2000 RPS. LiteLLM is asked to use its Rust path (`rust: true`, `LITELLM_RUST=1`); every run probes which path actually answered and records it. Agent Router is skipped (its standalone default config is OpenAI-format only). |

Reported per run:

- throughput, success %, mean/p50/p90/p99/max
- **time to first byte** (streaming)
- 429 / 5xx / other errors
- peak in-flight requests
- gateway **avg and peak CPU, avg and peak memory** over the measured window (warm-up excluded)
- **mock CPU**, to prove the mock wasn't the bottleneck
- **US$ per 1M requests**
- gateway **state** after each test (ok / crashed / out-of-memory kill), with the gateway's own log in `gwlogs/`
- **test hygiene**: CPU used on the gateway host by anything other than the gateway, and EC2 network-allowance drops (ENA counters) on both hosts

`environment.md` records instance types, kernel, Docker and the **exact image digests**. `timeseries/` keeps per-second CPU and memory, and `histograms/` keeps a **latency histogram for every test** (fortio's own for the Lin runs), for long-tail charts.

About 2.5 to 3 hours and US$8 with the defaults (3 pairs, 4 gateways, 5 scenarios, headline tests repeated 3 times). The script checks your EC2 vCPU quota first (it needs 60 vCPUs). **Repeats:** the headline tests (the Lin runs, the top overhead rate and the top realistic rate) run **3 times** (`HEADLINE_REPEATS`), and the report adds a repeatability table with mean, lowest and highest. Options: `PARALLEL=0` (one shared load generator, slower, fewer vCPUs), `SCENARIOS="lin realistic"`, `GATEWAYS="agentgateway bifrost"`, `GW_TYPES="c7g.xlarge c7i.xlarge"`, `KEEP=1`.

### Fairness settings (what we changed from defaults, and why)

| Setting | Applies to | Why |
|---|---|---|
| Same CPU and memory limits (all vCPUs of the host, 6 GB on EC2), same open-file limit (1,048,576) | all gateways and the mock | No gateway is held back by a container default |
| Host networking on EC2 | all gateways and the mock | Removes Docker NAT and the userland proxy from the path. Closer to a pod on EKS with the VPC CNI. |
| Request logging, config store and log store off; `initial_pool_size` 15000, `buffer_size` 20000, `concurrency` 10000; `GOMEMLIMIT` at 90% of the memory limit | Bifrost | Bifrost's own published t3.xlarge benchmark settings and Docker tuning guide. Logging to its SQLite store is on by default and slows it down a lot; the others log nothing to disk here either. |
| Circuit breakers raised to 65,536 towards the model (`BackendTrafficPolicy`) and on its internal body-processor cluster `ai-gateway-extproc-uds` (Envoy runtime keys in an EnvoyProxy bootstrap patch, `agentrouter/config-extproc.yaml`, `AR_TUNED=2`) | Agent Router | Envoy's default caps each cluster at 1,024 concurrent requests, which a streaming test passes easily. No Gateway API policy reaches the extproc cluster (envoyproxy/gateway#9997); runtime keys do. `AR_TUNED=1` raises only the model side, `AR_TUNED=0` tests the defaults. If a config fails to start, the run retries, then falls back and the report says so. Each test saves Envoy's limits and overflow counters in `gwlogs/*.envoy-limits.txt`. |
| `num_workers` = vCPUs, `LITELLM_RUST=1`, `rust: true` on the Anthropic model, no database | LiteLLM | Matches LiteLLM's guidance and Lin Sun's Rust-mode benchmark |
| Concurrency 40,000, queue 80,000, pool 40,000 (`BIFROST_DATA=./bifrost/data-highconc`) | Bifrost, high-rate streaming runs only | Its published settings cap a provider at 10,000 requests in flight, below the open streams at 4,000 req/s and up. Raising it did not change Bifrost's results |
| Memory: 6 GB on 4 vCPU; `GW_MEM_PER_VCPU` (1.5 or 1.75 GB per vCPU) on larger instances | all gateways | Same limit for every gateway on a given host |
| No auth, no retries, no logging to disk | all | Every gateway does the same work: parse, route, proxy, stream |
| LiteLLM Rust gateway (1.112+): `LITELLM_RUST_FIRST=1 LITELLM_MASTER_KEY=sk-benchmark LITELLM_CONFIG=./litellm/config-rustfirst.yaml` | LiteLLM, `/v1/messages` scenarios only | LiteLLM's Rust front door (1.112.0+) answers `/v1/messages` itself only for a caller with the master key, under a config it fully honors. With the key only in the environment, or with extra settings, it forwards to Python. The report says which server answered each test, from LiteLLM's own logs. LiteLLM checks the key on every request; the other gateways run without auth |

Defaults everywhere else. Image versions are pinned (multi-arch digests in `docker-compose.yml`); `environment.md` records the digests and version labels actually run.

### Known limitations

- One gateway instance per test, no Kubernetes control plane. Real deployments add replicas, auth, logging and policies, which all cost CPU.
- The mock is not a real model. It isolates the gateway, which is the point, but token counting on real streams, tool calls and multimodal payloads are not exercised.
- The overhead figures include two in-AZ network trips (0.1 to 0.3 ms in total) that the direct baseline does not have. They are the same for every gateway.
- Results are for the versions pinned here (the 8 Dec 2026 article: agentgateway 1.8.1, Bifrost 2.8.0, Agent Router 1.3.0, LiteLLM 1.112.2; digests in each run's `environment.md`). All four projects move fast.
- On instances with 8 or more vCPU, Lin Sun's method (32 connections) measures the load generator, not the gateway; use the fixed-rate and streaming scenarios there.

## AWS AgentCore Gateway (managed) vs direct

`ec2/agentcore-ec2.sh` tests AWS's managed gateway against the same mock LLM:

```bash
AWS_PROFILE=<your-profile> ./ec2/agentcore-ec2.sh
```

It creates a load-generator EC2 instance and a **CloudFront** distribution, so the mock has the public HTTPS URL that AgentCore needs. It also creates a **Cognito** machine client (for JWT auth to the gateway), an IAM role, an API-key credential provider, the **AgentCore Gateway** and an **inference target** pointing at the mock.

It compares three paths at the same rates:

- **private:** straight to the mock
- **cloudfront:** over the public HTTPS path, without AgentCore
- **agentcore:** through AgentCore Gateway

**AgentCore's own added latency = agentcore minus cloudfront.** Scenarios: overhead (50/200/500 req/s), realistic streaming with errors (20/100/200), and the Anthropic Messages API (200).

Everything is deleted at the end. CloudFront takes a few minutes to disable and delete; if it can't finish, it's left **disabled** (no cost) and the script says so. A full list of what was created is written to `results/agentcore-<ts>/resources.txt`.

Needs a recent AWS CLI v2 that supports AgentCore inference targets (`brew upgrade awscli`). Takes about 60 to 75 minutes and costs about US$2 to 3. Check your AgentCore Gateway quotas first: the script prints them, and the rates must stay under them.

## What's here

| Path | What |
|---|---|
| `mock/` | Go mock LLM: `/v1/chat/completions`, normal and SSE streaming, `LATENCY_MS` delay |
| `bench/` | Go load generator: fixed-RPS (open loop) or fixed-concurrency (closed loop); reports success %, mean/p50/p90/p99/max |
| `agentgateway/config.yaml` | agentgateway standalone config, `llm:` block, OpenAI provider pointed at the mock |
| `agentrouter` (compose only) | Agent Router standalone (`aigw run`), pointed at the mock via `OPENAI_BASE_URL`. Kubernetes mode (Envoy Gateway + CRDs) is how most teams deploy it; standalone uses the same Envoy data plane. |
| `litellm/config.yaml` | LiteLLM proxy pointed at the same mock (reference point, as in Bifrost's benchmark) |
| `bifrost/data/config.json` | Bifrost config, OpenAI provider with `base_url` set to the mock, config store off (file is the only source of truth) |
| `docker-compose.yml` | mock + four gateways + bench, pinned images, shared limits |
| `run.sh` | local orchestration, stats sampling and results table |
| `ec2/benchmark-ec2.sh` | EC2 run: hosts, scenarios, sampling, report, cleanup |
| `ec2/agentcore-ec2.sh` | AWS AgentCore Gateway test |
| `tools/sampler.sh` | per-second cgroup CPU/memory sampler (exits with its container) |
| `agentrouter/config-tuned.yaml` | Agent Router config: its default routing (Gateway `aigw-run`, port 1975, one OpenAI backend) plus raised circuit-breaker limits |
| `ec2/gap-runs.sh` | Every follow-up run behind the article, one named step each (`./ec2/gap-runs.sh` lists them): latest releases, LiteLLM Rust, retries off, Bifrost memory, 8 and 16 vCPU scaling, high-rate streaming |
| `agentrouter/config-extproc.yaml` | Agent Router config with the extproc circuit breaker raised as well (used in the article) |
| `bifrost/data-highconc/config.json` | Bifrost config with concurrency, queue and pool raised for very high stream counts |
| `litellm/config-rustfirst.yaml`, `config-rustfirst-noretry.yaml` | LiteLLM configs its Rust gateway fully honors, with and without retries |
| `tools/make_scaling_chart.py`, `tools/make_cost_chart.py` | Charts 11 and 12 (streaming by instance size; Kubernetes vs dedicated EC2 cost) |
| `tools/make_charts.py` | `python3 tools/make_charts.py results/ec2-<ts>`: charts, chart-data.csv and summary.md (headline numbers, yearly cost model, status of every test) |

## Endpoints while it's up

| | API | UI / admin |
|---|---|---|
| agentgateway | `http://localhost:3000/v1/chat/completions` (model `gpt-4o-mini`) | `http://localhost:15000/ui`, metrics on `:15020/metrics` |
| Bifrost | `http://localhost:8080/v1/chat/completions` (model `openai/gpt-4o-mini`) | `http://localhost:8080`, metrics on `/metrics` |
| LiteLLM | `http://localhost:4000/v1/chat/completions` (model `gpt-4o-mini`) | `/health` |
| Agent Router (formerly Envoy AI Gateway) | `http://localhost:1975/v1/chat/completions` (model `gpt-4o-mini`) | admin on `:1064` |
| Mock | `http://localhost:8000` | `/stats` shows the request count |

## Feature comparison (as at Nov 2026; check against current docs)

| | agentgateway | Bifrost |
|---|---|---|
| Backer / governance | Solo.io, donated to the Linux Foundation | Maxim AI (H3 Labs), single vendor |
| Language | Rust | Go |
| License | Apache 2.0 | Apache 2.0 (OSS core) plus a paid Enterprise tier |
| Primary design | Agent connectivity data plane: LLM, MCP, A2A | LLM gateway first, MCP gateway added, A2A "Agent Gateway" added Oct 2026 |
| Kubernetes model | Gateway API native via the kgateway control plane | Helm chart, runs as an app; not a Gateway API implementation |
| Config | YAML / xDS; CRDs on K8s | `config.json`, web UI, REST API (`/api/...`) |
| Providers | OpenAI, Anthropic, Bedrock, Vertex, Gemini, Azure, custom | 20+ incl. Bedrock, Vertex, Azure, Anthropic, custom OpenAI-compatible |
| Failover / LB | Backend priority/failover, load balancing | Weighted keys, fallbacks, adaptive LB (Enterprise) |
| Consumer governance | JWT/OIDC auth, CEL authorisation policies, local and global rate limits incl. token-based | Virtual keys with hierarchical budgets, rate limits, model allow-lists (OSS) |
| Guardrails | Regex, moderation, webhook, cloud guardrail integrations | Enterprise only (PII, moderation, policy) |
| Semantic cache | Not a headline feature | Yes (OSS) |
| MCP | Native: federation, tool authz, OAuth, stdio/SSE/streamable HTTP | MCP gateway, virtual MCPs, tool filtering per virtual key |
| A2A | Native | New (Oct 2026) |
| Observability | OpenTelemetry traces, Prometheus metrics, access logs, built-in UI | Prometheus, OTel, built-in request log DB and dashboard |
| SSO / RBAC for admins | Via Solo Enterprise for agentgateway | Enterprise (Okta, Entra, etc.) |
| HA / clustering | Stateless data plane, scale horizontally | Cluster mode is Enterprise |

### What to check by hand once it's running

1. **Ops fit.** If you already run a Gateway API implementation for ingress, check how each gateway fits it: agentgateway plugs into Gateway API resources; Bifrost and LiteLLM run as apps behind your ingress. That means one control model versus two, with different separation of concerns.
2. **Governance UX.** Create a virtual key with a budget in the Bifrost UI. Then do the equivalent in agentgateway (a JWT policy plus a token rate limit) and in the others. Compare how a platform team would hand this to app teams.
3. **Feature licensing.** Some features are in paid tiers (for example Bifrost guardrails, SSO and clustering; Solo Enterprise for agentgateway). List which ones your organisation actually needs.
4. **MCP.** Add the same MCP server to each and check tool filtering per consumer.
5. **Real provider.** Swap the mock base URL for Bedrock or OpenAI and re-run the smoke test with a real key.

## License

Apache License 2.0. See [LICENSE](LICENSE).
