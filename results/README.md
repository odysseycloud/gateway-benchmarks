# Results

Each folder is one run of `ec2/benchmark-ec2.sh` (named by its start date and time). Every run folder has `results.md` (the report), `raw.tsv` (one row per test), `environment.md` (exact image digests and instance details), per-second CPU and memory in `timeseries/`, latency histograms in `histograms/` and gateway logs in `gwlogs/`.

| Folder | What it is | Used in the blog |
|---|---|---|
| `combined-20261203/` | The main run below, with Agent Router's rows replaced by its v1.3.0 re-run. Charts 1 to 9 and `charts/summary.md` | Yes, sections 1 to 5, chip comparison, cost |
| `ec2-20261202-001922/` | Main run: all four gateways, 3 chips, about 280 tests, headline tests repeated 3 times. Its Agent Router image was a nightly build | Via `combined-20261203/` |
| `ec2-20261203-174900/` | Agent Router re-run on the v1.3.0 release | Via `combined-20261203/` |
| `ec2-20261203-001616/` | LiteLLM 1.112.0 Rust gateway vs agentgateway and Bifrost on `/v1/messages`. Chart 10 | Yes, section 6 |
| `ec2-20261203-000452/` | Diagnostic: confirming LiteLLM's Rust gateway answers when given the master key | No |
| `ec2-20261202-214940/`, `ec2-20261202-225814/` | LiteLLM 1.112.0 attempts where its Rust gateway forwarded every request to Python (master key not in the config) | No, kept to show the failure mode |
| `ec2-20261201-233443/`, `ec2-20261202-000331/` | Short smoke tests of the kit before the main run | No |
| `ec2-20261201-232105/` | Smoke test that hung on an SSH bug, fixed before the main run | No |

An earlier full run (29 Nov) is not published: its CPU and memory samplers were never stopped, so each test ran with more background load than the one before. The blog describes it under "What we got wrong the first time".
