# Results

The runs behind the 8 Dec 2026 article are at the top level, plus `scaling-20261207/` for the larger instances; earlier runs are in `archive/`. Each folder is one run of `ec2/benchmark-ec2.sh` (named by its start date and time). Every run folder has `results.md` (the report), `raw.tsv` (one row per test), `environment.md` (exact image digests and instance details), per-second CPU and memory in `timeseries/`, latency histograms in `histograms/` and gateway logs in `gwlogs/`.

| Folder | What it is | Used in the blog |
|---|---|---|
| `ec2-20261207-002934/` | **Current main run (7 Dec 2026), latest releases:** agentgateway 1.8.1, Bifrost 2.8.0, Agent Router 1.3.0 with its extproc limit raised (`agentrouter/config-extproc.yaml`), LiteLLM 1.112.2 (Python path). 3 chips, 282 tests. Charts 1 to 9 | Yes, sections 1 to 5, chip comparison, cost |
| `ec2-20261207-005759/` | LiteLLM 1.112.2 Rust gateway vs agentgateway and Bifrost on `/v1/messages`, 3 chips. Chart 10 | Yes, section 6 |
| `ec2-20261207-022621/` | LiteLLM Rust config with retries off: requests go to its Python server, which runs out of memory | Yes, section 6 |
| `ec2-20261207-024825/` | Bifrost streaming at 2,000 req/s with 24 GB on r8g.xlarge (4 vCPU): memory levels off at about 11.5 GB, then CPU-bound | Yes, section 4 |
| `ec2-20261206-232831/` | Agent Router check: extproc limit raised, Envoy runtime and overflow counters in `gwlogs/*.envoy-limits.txt` | Yes, section 4 |
| `ec2-20261206-234101/`, `ec2-20261207-003057/` | Smoke tests on the latest releases (the first skipped LiteLLM 1.112.2: empty master key, since fixed in the kit) | No |
| *Earlier runs, in `archive/` (28 Nov to 3 Dec)* | *Previous releases, kept for the record; `archive/ec2-20261203-174900/` is the Agent Router default-limit result quoted in section 4* | |
| `archive/combined-20261203/` | Superseded. The 2 Dec main run, with Agent Router's rows replaced by its v1.3.0 re-run. Charts 1 to 9 and `charts/summary.md` | No (first version of the article) |
| `archive/ec2-20261202-001922/` | Main run: all four gateways, 3 chips, about 280 tests, headline tests repeated 3 times. Its Agent Router image was a nightly build | Via `archive/combined-20261203/` |
| `archive/ec2-20261203-174900/` | Agent Router re-run on the v1.3.0 release | Via `archive/combined-20261203/` |
| `archive/ec2-20261203-001616/` | LiteLLM 1.112.0 Rust gateway vs agentgateway and Bifrost on `/v1/messages`. Chart 10 | Yes, section 6 |
| `archive/ec2-20261203-000452/` | Diagnostic: confirming LiteLLM's Rust gateway answers when given the master key | No |
| `archive/ec2-20261202-214940/`, `archive/ec2-20261202-225814/` | LiteLLM 1.112.0 attempts where its Rust gateway forwarded every request to Python (master key not in the config) | No, kept to show the failure mode |
| `archive/ec2-20261201-233443/`, `archive/ec2-20261202-000331/` | Short smoke tests of the kit before the main run | No |
| `archive/ec2-20261201-232105/` | Smoke test that hung on an SSH bug, fixed before the main run | No |

An earlier full run (29 Nov) is not published: its CPU and memory samplers were never stopped, so each test ran with more background load than the one before. The blog describes it under "What we got wrong the first time".
