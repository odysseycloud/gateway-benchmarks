#!/usr/bin/env bash
# Follow-up runs that close the open questions from the first write-up.
#
#   ./ec2/gap-runs.sh ar-check        ~20 min  Agent Router, Graviton4, streaming at 2,000 req/s, extproc limit raised.
#                                              Run this first: it shows whether the raised limit takes effect.
#   ./ec2/gap-runs.sh smoke           ~25 min  Quick pass of every gateway on the latest releases (catches config breaks).
#   ./ec2/gap-runs.sh main            ~2.5 h   Everything again on the latest releases, all three chips. Agent Router runs
#                                              with its extproc limit raised; its default-limit numbers come from the
#                                              3 Dec run, which used the same v1.3.0 release.
#   ./ec2/gap-runs.sh ar-default      ~45 min  Optional: Agent Router at its default limit again (only if v1.3.0 is superseded).
#   ./ec2/gap-runs.sh litellm-rust    ~45 min  /v1/messages: agentgateway, Bifrost, LiteLLM's Rust gateway (latest).
#   ./ec2/gap-runs.sh litellm-noretry ~15 min  LiteLLM Rust gateway streaming with retries off: does it stay on Rust?
#   ./ec2/gap-runs.sh bifrost-mem     ~15 min  Bifrost streaming at 2,000 req/s with 24 GB: leak, or just a bigger footprint?
#   ./ec2/gap-runs.sh scaling         ~1 h     All gateways on 8 and 16 vCPU (memory scaled 1.5 GB per vCPU).
#   ./ec2/gap-runs.sh scaling-rust    ~45 min  /v1/messages on 8 and 16 vCPU: agentgateway, Bifrost, LiteLLM's Rust gateway.
#   ./ec2/gap-runs.sh streaming-big   ~50 min  Streaming at 1,000 / 2,000 / 4,000 req/s on 8 and 16 vCPU (14 / 28 GB): how much
#                                              CPU and memory each gateway needs to stream cleanly, and what that costs.
#   ./ec2/gap-runs.sh streaming-big-rust ~40 min  The same on /v1/messages for LiteLLM's Rust gateway (with agentgateway, Bifrost).
#   ./ec2/gap-runs.sh bifrost-big     ~35 min  Bifrost streaming at 2,000 / 4,000 req/s on 8 and 16 vCPU with its concurrency raised
#                                              from 10,000 to 40,000 (bifrost/data-highconc), OpenAI and Anthropic formats.
#   ./ec2/gap-runs.sh streaming-max   ~40 min  Streaming at 6,000 / 8,000 req/s (up to ~22,000 open streams) on 16 vCPU / 28 GB:
#                                              agentgateway, Agent Router, Bifrost (concurrency raised). Where each one tops out.
#   ./ec2/gap-runs.sh streaming-max-ar ~25 min Agent Router alone at 6,000 / 8,000 (re-run: its first attempt fell back to the default limit).
#   ./ec2/gap-runs.sh streaming-max-rust ~30 min  The same on /v1/messages with LiteLLM's Rust gateway.
#   ./ec2/gap-runs.sh all                      All of the above, one after another.
#
# Each step writes its own results/ec2-<timestamp>/ folder. Steps can run side by side in separate terminals
# if your EC2 vCPU quota in ap-southeast-2 allows it (the script checks the quota before it starts).
# Usage: AWS_PROFILE=<profile> ./ec2/gap-runs.sh <step>
set -euo pipefail
cd "$(dirname "$0")/.."

# Latest releases as of 6 Dec 2026. The run records the exact digests in environment.md.
export AGW_IMAGE=${AGW_IMAGE:-cr.agentgateway.dev/agentgateway:v1.8.1}
export BIFROST_IMAGE=${BIFROST_IMAGE:-maximhq/bifrost:v2.8.0}
export LITELLM_IMAGE=${LITELLM_IMAGE:-ghcr.io/berriai/litellm:v1.112.2}
# Agent Router v1.3.0 (18 Nov 2026) is still the latest release: docker-compose.yml already pins it.

# Agent Router always with its extproc limit raised (agentrouter/config-extproc.yaml), unless overridden.
export AR_TUNED=${AR_TUNED:-2}
B=./ec2/benchmark-ec2.sh
RUST="LITELLM_RUST_FIRST=1 LITELLM_MASTER_KEY=sk-benchmark"

step() {
  echo; echo "######## $1"; shift
  env "$@" bash "$B"
}

run() {
  case $1 in
    ar-check)        step "$1" GATEWAYS=agentrouter AR_TUNED=2 GW_TYPES=c8g.xlarge SCENARIOS=realistic REALISTIC_RATES=2000 HEADLINE_REPEATS=1 ;;
    smoke)           step "$1" QUICK=1 ;;
    main)            step "$1" AR_TUNED=2 ;;
    ar-default)      step "$1" GATEWAYS=agentrouter AR_TUNED=1 SCENARIOS="lin overhead realistic largeprompt" ;;
    litellm-rust)    step "$1" GATEWAYS="agentgateway bifrost litellm" $RUST LITELLM_CONFIG=./litellm/config-rustfirst.yaml \
                          SCENARIOS="linanthropic anthropic realisticanthropic" ANTHROPIC_RATES="500 2000 5000" ;;
    litellm-noretry) step "$1" GATEWAYS=litellm $RUST LITELLM_CONFIG=./litellm/config-rustfirst-noretry.yaml \
                          GW_TYPES=c8g.xlarge SCENARIOS=realisticanthropic ANTHROPIC_REALISTIC_RATES="500 1000 2000" ;;
    bifrost-mem)     step "$1" GATEWAYS=bifrost GW_TYPES=r8g.xlarge GW_MEM_GIB=24 PRICE_OVERRIDE="r8g.xlarge=0" \
                          SCENARIOS=realistic REALISTIC_RATES=2000 ;;
    scaling-ar)      step "$1" GATEWAYS=agentrouter GW_TYPES="c8g.2xlarge c8g.4xlarge" LOADGEN_TYPE=c7g.8xlarge GW_MEM_PER_VCPU=1.5 PARALLEL=0 \
                          SCENARIOS="lin overhead" OVERHEAD_RATES="5000 10000 20000" ;;
    scaling)         step "$1" GW_TYPES="c8g.2xlarge c8g.4xlarge" LOADGEN_TYPE=c7g.8xlarge GW_MEM_PER_VCPU=1.5 \
                          SCENARIOS="lin overhead" OVERHEAD_RATES="5000 10000 20000" ;;
    scaling-rust)    step "$1" GATEWAYS="agentgateway bifrost litellm" $RUST LITELLM_CONFIG=./litellm/config-rustfirst.yaml \
                          GW_TYPES="c8g.2xlarge c8g.4xlarge" LOADGEN_TYPE=c7g.8xlarge GW_MEM_PER_VCPU=1.5 \
                          SCENARIOS="linanthropic anthropic" ANTHROPIC_RATES="5000 10000 20000" ;;
    streaming-big)   step "$1" GW_TYPES="c8g.2xlarge c8g.4xlarge" LOADGEN_TYPE=c7g.8xlarge GW_MEM_PER_VCPU=1.75 AR_TUNED=2 \
                          SCENARIOS=realistic REALISTIC_RATES="1000 2000 4000" ;;
    streaming-big-rust) step "$1" GATEWAYS="agentgateway bifrost litellm" $RUST LITELLM_CONFIG=./litellm/config-rustfirst.yaml \
                          GW_TYPES="c8g.2xlarge c8g.4xlarge" LOADGEN_TYPE=c7g.8xlarge GW_MEM_PER_VCPU=1.75 \
                          SCENARIOS=realisticanthropic ANTHROPIC_REALISTIC_RATES="1000 2000 4000" ;;
    bifrost-big)     step "$1" GATEWAYS=bifrost BIFROST_DATA=./bifrost/data-highconc GW_TYPES="c8g.2xlarge c8g.4xlarge" \
                          LOADGEN_TYPE=c7g.8xlarge GW_MEM_PER_VCPU=1.75 SCENARIOS="realistic realisticanthropic" \
                          REALISTIC_RATES="2000 4000" ANTHROPIC_REALISTIC_RATES="2000 4000" ;;
    streaming-max)   step "$1" GATEWAYS="agentgateway agentrouter bifrost" BIFROST_DATA=./bifrost/data-highconc \
                          GW_TYPES=c8g.4xlarge LOADGEN_TYPE=c7g.8xlarge GW_MEM_PER_VCPU=1.75 \
                          SCENARIOS=realistic REALISTIC_RATES="6000 8000" ;;
    streaming-max-ar) step "$1" GATEWAYS=agentrouter GW_TYPES=c8g.4xlarge LOADGEN_TYPE=c7g.8xlarge GW_MEM_PER_VCPU=1.75 \
                          SCENARIOS=realistic REALISTIC_RATES="6000 8000" ;;
    streaming-max-rust) step "$1" GATEWAYS="agentgateway litellm" $RUST LITELLM_CONFIG=./litellm/config-rustfirst.yaml \
                          GW_TYPES=c8g.4xlarge LOADGEN_TYPE=c7g.8xlarge GW_MEM_PER_VCPU=1.75 \
                          SCENARIOS=realisticanthropic ANTHROPIC_REALISTIC_RATES="6000 8000" ;;
    all) for s in ar-check smoke main litellm-rust litellm-noretry bifrost-mem scaling scaling-rust streaming-big streaming-big-rust; do run "$s"; done ;;
    *) sed -n '2,27p' "$0"; exit 1 ;;
  esac
}
run "${1:-}"; exit $?   # exit on this line: bash reads scripts as it goes, so edits during a run cannot break it
