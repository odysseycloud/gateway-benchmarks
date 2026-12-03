#!/usr/bin/env bash
# Gateway benchmark: agentgateway vs Bifrost (vs LiteLLM)
#
#   ./run.sh              "published" test: same method as Bifrost's public benchmark
#                         (fixed RPS, 60 ms mock OpenAI, sustained load):
#                           phase 1: 500 RPS,  gateways capped at 2 vCPU (t3.medium-like)
#                           phase 2: 1500 RPS, gateways capped at 4 vCPU (use RATES="500:2 5000:4" on EC2)
#   ./run.sh sweep        closed-loop concurrency sweep (max throughput / tail latency)
#   ./run.sh smoke        bring up the stack and smoke test only
#   ./run.sh down         tear everything down
#
# Env: GATEWAYS="agentgateway bifrost agentrouter litellm"  DURATION=60s  WARMUP=10s  LATENCY_MS=60
#      RATES="500:2 5000:4" (rps:cpus per phase)  CONCURRENCY="10 50 200" (sweep)
#      AGW_IMAGE  BIFROST_IMAGE  LITELLM_IMAGE  GW_MEM=4g
set -euo pipefail
cd "$(dirname "$0")"

MODE=${1:-published}
GATEWAYS=${GATEWAYS:-"agentgateway bifrost agentrouter litellm"}
DURATION=${DURATION:-60s}
WARMUP=${WARMUP:-10s}
RATES=${RATES:-"500:2 1500:4"}
CONCURRENCY=${CONCURRENCY:-"10 50 200"}
STREAM_CONC=${STREAM_CONC:-50}
export LATENCY_MS=${LATENCY_MS:-60}
TS=$(date +%Y%m%d-%H%M%S)
OUT=results/$MODE-$TS.md
RAW=results/$MODE-$TS.tsv
mkdir -p results

DC=(docker compose)
"${DC[@]}" version >/dev/null 2>&1 || DC=(docker-compose)
PROFILES=(--profile bench)
[[ " $GATEWAYS " == *" litellm "* ]] && PROFILES+=(--profile litellm)

NCPU=$(docker info --format '{{.NCPU}}' 2>/dev/null || echo 2)
cap() { (( $1 > NCPU )) && echo "$NCPU" || echo "$1"; }
export MOCK_CPUS=${MOCK_CPUS:-$(cap 3)} BENCH_CPUS=${BENCH_CPUS:-$(cap 2)} GW_CPUS=${GW_CPUS:-$(cap 2)}
ARCH=$(docker info --format '{{.Architecture}}' 2>/dev/null || echo unknown)
if [[ "$(uname -m)" == "arm64" && "$ARCH" != "aarch64" ]]; then
  printf '!! Docker VM is %s on an Apple Silicon Mac: everything runs under emulation and results are invalid.\n   Fix: colima start gwbench --arch aarch64 --vm-type vz --cpu 10 --memory 12 && docker context use colima-gwbench\n' "$ARCH"
  [[ "${ALLOW_EMULATION:-}" == "1" || "$MODE" == "down" ]] || exit 1
fi
if (( NCPU < 8 )); then
  printf '!! Docker VM has %s CPUs. For the 5000 RPS phase give it 10+: colima stop && colima start --cpu 10 --memory 12\n' "$NCPU"
fi

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }

# name -> in-network URL, host URL, model
url_of()   { case $1 in direct) echo http://mock:8000/v1/chat/completions;; agentgateway) echo http://agentgateway:3000/v1/chat/completions;; bifrost) echo http://bifrost:8080/v1/chat/completions;; litellm) echo http://litellm:4000/v1/chat/completions;; agentrouter) echo http://agentrouter:1975/v1/chat/completions;; esac; }
host_of()  { case $1 in direct) echo http://localhost:8000/v1/chat/completions;; agentgateway) echo http://localhost:3000/v1/chat/completions;; bifrost) echo http://localhost:8080/v1/chat/completions;; litellm) echo http://localhost:4000/v1/chat/completions;; agentrouter) echo http://localhost:1975/v1/chat/completions;; esac; }
model_of() { case $1 in bifrost) echo openai/gpt-4o-mini;; *) echo gpt-4o-mini;; esac; }

if [[ "$MODE" == "down" ]]; then "${DC[@]}" --profile bench --profile litellm down -v; exit 0; fi

log "Building tools image and starting: mock $GATEWAYS"
# shellcheck disable=SC2086
"${DC[@]}" "${PROFILES[@]}" up -d --build mock $GATEWAYS

wait_for() { # name
  local name=$1 url model code i
  url=$(host_of "$name"); model=$(model_of "$name")
  for i in $(seq 1 90); do
    code=$(curl -s -o /dev/null -w '%{http_code}' -H 'Content-Type: application/json' -H 'Authorization: Bearer smoke' \
      -d "{\"model\":\"$model\",\"messages\":[{\"role\":\"user\",\"content\":\"hi\"}]}" "$url" || true)
    [[ "$code" == "200" ]] && { log "$name ready"; return 0; }
    sleep 2
  done
  echo "!! $name did not return 200 (last: $code). Logs:"; "${DC[@]}" "${PROFILES[@]}" logs --tail 40 "$name"; return 1
}
wait_for direct
for g in $GATEWAYS; do wait_for "$g"; done

smoke() { # name
  local url model; url=$(host_of "$1"); model=$(model_of "$1")
  log "Smoke: $1 (non-streaming)"
  curl -s -H 'Content-Type: application/json' -H 'Authorization: Bearer smoke' \
    -d "{\"model\":\"$model\",\"messages\":[{\"role\":\"user\",\"content\":\"hi\"}]}" "$url"; echo
  log "Smoke: $1 (streaming, first 3 lines)"
  curl -sN -H 'Content-Type: application/json' -H 'Authorization: Bearer smoke' \
    -d "{\"model\":\"$model\",\"stream\":true,\"messages\":[{\"role\":\"user\",\"content\":\"hi\"}]}" "$url" | head -3 || true; echo
}
for g in $GATEWAYS; do smoke "$g"; done

if [[ "$MODE" == "smoke" ]]; then
  log "Smoke only. UIs: agentgateway http://localhost:15000/ui  bifrost http://localhost:8080  agentrouter admin http://localhost:1064"; exit 0
fi

cid() { "${DC[@]}" "${PROFILES[@]}" ps -q "$1"; }

# Sample docker stats while a command runs. cmd stdout -> outfile; prints "peakMiB avgCPU%"
with_stats() { # container outfile cmd...
  local c=$1 o=$2 f sp; shift 2
  f=$(mktemp)
  ( while true; do docker stats --no-stream --format '{{.CPUPerc}} {{.MemUsage}}' "$c" >>"$f" 2>/dev/null; sleep 1; done ) &
  sp=$!
  "$@" >"$o"
  kill $sp 2>/dev/null; wait $sp 2>/dev/null || true
  awk '{
      cpu=$1; gsub("%","",cpu); s+=cpu; n++;
      m=$2; v=m+0; u=m; gsub(/[0-9.]/,"",u);
      if(u=="GiB")v*=1024; else if(u=="KiB")v/=1024; else if(u=="B")v/=1048576;
      if(v>pk)pk=v
    } END { if(n==0){print "n/a n/a"} else printf "%.0f %.0f\n", pk, s/n }' "$f"
  rm -f "$f"
}

printf 'phase\ttarget\tmode\tload\trequests\terrors\trps\tmean\tp50\tp90\tp99\tmax\tsuccess\tpeak_mem_mib\tavg_cpu_pct\n' >"$RAW"

bench_one() { # phase name mode(rate|conc|stream) load
  local phase=$1 name=$2 mode=$3 load=$4 args stats line
  case $mode in
    rate)   args=(-rate "$load");;
    conc)   args=(-c "$load");;
    stream) args=(-c "$load" -stream);;
  esac
  log "[$phase] $name $mode=$load for $DURATION"
  local run=( "${DC[@]}" "${PROFILES[@]}" run --rm -T bench -name "$name" -url "$(url_of "$name")" -model "$(model_of "$name")"
              -d "$DURATION" -warmup "$WARMUP" "${args[@]}" )
  if [[ "$name" == "direct" ]]; then
    "${run[@]}" | tail -1 >/tmp/gwbench_line; stats="- -"
  else
    stats=$(with_stats "$(cid "$name")" /tmp/gwbench_line bash -c '"$@" | tail -1' _ "${run[@]}")
  fi
  line=$(cat /tmp/gwbench_line)
  local n l req err rps mean p50 p90 p99 max succ pk cpu
  read -r n l req err rps mean p50 p90 p99 max succ _rest <<<"$line"
  read -r pk cpu <<<"$stats"
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$phase" "$name" "$mode" "$load" "$req" "$err" "$rps" "$mean" "$p50" "$p90" "$p99" "$max" "$succ" "$pk" "$cpu" >>"$RAW"
  printf '   rps=%s mean=%sms p50=%sms p99=%sms success=%s%% peak=%sMiB cpu=%s%%\n' "$rps" "$mean" "$p50" "$p99" "$succ" "$pk" "$cpu"
}

set_cpus() { # cpus
  local g c; c=$(cap "$1")
  [[ "$c" != "$1" ]] && echo "!! capping gateways at $c vCPU (Docker VM has $NCPU)"
  set -- "$c"
  for g in $GATEWAYS; do docker update --cpus "$1" "$(cid "$g")" >/dev/null; done
}

idle_line=""
for g in $GATEWAYS; do idle_line+="$g $(docker stats --no-stream --format '{{.MemUsage}}' "$(cid "$g")" | awk '{print $1}'), "; done

if [[ "$MODE" == "published" ]]; then
  for spec in $RATES; do
    rate=${spec%%:*}; cpus=$(cap "${spec##*:}")
    phase="${rate}rps@${cpus}vCPU"
    set_cpus "$cpus"
    bench_one "$phase" direct rate "$rate"
    for g in $GATEWAYS; do bench_one "$phase" "$g" rate "$rate"; sleep 3; done
  done
elif [[ "$MODE" == "sweep" ]]; then
  set_cpus "${GW_CPUS:-2}"
  for c in $CONCURRENCY; do
    bench_one "c$c" direct conc "$c"
    for g in $GATEWAYS; do bench_one "c$c" "$g" conc "$c"; done
  done
  bench_one "stream-c$STREAM_CONC" direct stream "$STREAM_CONC"
  for g in $GATEWAYS; do bench_one "stream-c$STREAM_CONC" "$g" stream "$STREAM_CONC"; done
else
  echo "unknown mode: $MODE"; exit 2
fi

img() { docker inspect --format '{{.Config.Image}}' "$(cid "$1")"; }
log "Writing $OUT"
{
  echo "# Gateway benchmark: $MODE ($TS)"
  echo
  echo "Mock OpenAI upstream latency ${LATENCY_MS} ms. ${DURATION} measured per run after ${WARMUP} warm-up. Gateway memory limit ${GW_MEM:-4g}."
  echo
  for g in $GATEWAYS; do echo "- $g: \`$(img "$g")\`"; done
  echo
  echo "Idle memory: ${idle_line%, }"
  echo
  echo "Overhead = gateway latency minus direct-to-mock latency in the same phase (what a caller actually feels: HTTP + JSON + routing)."
  echo
  echo "| Phase | Target | Achieved RPS | Success % | Mean ms | p50 ms | p99 ms | Max ms | Mean overhead µs | p50 overhead µs | p99 overhead µs | Peak mem MiB | Avg CPU % |"
  echo "|---|---|---|---|---|---|---|---|---|---|---|---|---|"
  awk -F'\t' 'NR>1 { rows[NR]=$0; if($2=="direct"){dm[$1]=$8; d50[$1]=$9; d99[$1]=$11} }
    END { for(i=2;i<=NR;i++){ split(rows[i],f,"\t"); ph=f[1];
        if(f[2]=="direct"){om="baseline"; o50="baseline"; o99="baseline"}
        else if(f[13]+0==0){om="n/a"; o50="n/a"; o99="n/a"}
        else { om=sprintf("%+.0f",(f[8]-dm[ph])*1000); o50=sprintf("%+.0f",(f[9]-d50[ph])*1000); o99=sprintf("%+.0f",(f[11]-d99[ph])*1000) }
        printf "| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |\n", ph,f[2],f[7],f[13],f[8],f[9],f[11],f[12],om,o50,o99,f[14],f[15] } }' "$RAW"
  echo
  echo "Bifrost's published figures for reference (their method, their hardware): 11 µs internal overhead at 5,000 RPS on t3.xlarge, 59 µs on t3.medium, 100% success; peak memory ~120 MB at 500 RPS. Their 11 µs excludes HTTP handling and JSON marshalling, so expect the end-to-end overhead above to be higher for every gateway."
} >"$OUT"
cat "$OUT"
log "Done. Raw: $RAW   UIs: agentgateway http://localhost:15000/ui  bifrost http://localhost:8080"
