#!/usr/bin/env bash
# AI gateway benchmarks on real EC2 hardware.
#
# For every gateway instance type in GW_TYPES this creates a *pair*:
#   - a gateway host (the instance type under test)
#   - its own load-generator host (runs the mock LLM, our load generator and fortio)
# Pairs run in parallel (PARALLEL=1, default) so Graviton and Intel are tested at the same time.
#
# Scenarios (SCENARIOS, default all):
#   lin          Lin Sun's method: fortio, 32 connections, instant mock, 1 KB request/response.
#                Max throughput for 3 s, then fixed 3000 QPS for 30 s.
#   overhead     Fixed rate (OVERHEAD_RATES), 60 ms mock, 1 KB, non-streaming. Comparable to vendor benchmarks.
#   realistic    Fixed rate (REALISTIC_RATES), streaming, 0.5-5 s responses (20% before first token),
#                8 KB prompts, 2 KB answers in 50 chunks, 1% injected 429/500 errors.
#   largeprompt  1000 RPS, 64 KB prompts, 60 ms mock.
#   linanthropic Lin Sun's method on the Anthropic Messages API (/v1/messages), as in her LiteLLM Rust-mode post.
#                Not in the default set: SCENARIOS="linanthropic". Agent Router is skipped (OpenAI format only).
#   realisticanthropic  The realistic scenario on the Anthropic Messages API (streaming, errors), for LiteLLM's Rust path.
#                Not in the default set. Rates: ANTHROPIC_REALISTIC_RATES (default "200 500 1000 2000").
#   anthropic    ANTHROPIC_RATES (default 2000) RPS, Anthropic Messages API (/v1/messages), 60 ms mock, 1 KB. LiteLLM uses its Rust path.
#                (Agent Router is skipped here: its standalone mode is OpenAI-format only.)
#
# Usage:  AWS_PROFILE=<profile> ./ec2/benchmark-ec2.sh
#         AWS_PROFILE=<profile> ./ec2/benchmark-ec2.sh cleanup [run-name]   delete leftovers (all runs, or one run)
# Env:    AWS_REGION=ap-southeast-2  GW_TYPES="c7g.xlarge c8g.xlarge c7i.xlarge"  LOADGEN_TYPE=c7g.4xlarge
#         GATEWAYS="agentgateway bifrost agentrouter litellm"  SCENARIOS="lin overhead realistic largeprompt anthropic"
#         OVERHEAD_RATES="500 2000 5000"  REALISTIC_RATES="200 1000 2000"  DURATION=60s  WARMUP=10s
#         PARALLEL=1  KEEP=1 (leave instances running)  HEADLINE_REPEATS=3 (repeat lin + top overhead/realistic rates)
#         QUICK=1  smoke test of the whole pipeline: one host (c8g.xlarge), short runs, low rates. ~25 min, < US$1.
#         AR_TUNED=2 also raise the limit on Agent Router's own body-processor cluster (ai-gateway-extproc-uds)
#                   through Envoy runtime keys in its bootstrap (agentrouter/config-extproc.yaml). Falls back to 1.
#         GW_MEM_GIB=6 (default) memory limit per gateway; GW_MEM_PER_VCPU=1.5 scales it with the host's vCPUs.
#         AR_TUNED=1 (default) raise Agent Router's Envoy circuit-breaker limits (default 1024 concurrent requests per
#                   backend) so it is not capped by a default. Falls back to the default config if the tuned one fails.
#
# Fairness and hygiene (why the numbers can be trusted):
#   - Each gateway runs alone, fresh container, host networking (no Docker NAT; like a pod on EKS with VPC CNI),
#     the same open-file limit, the same CPU and memory limits. Gateway order is rotated per host.
#   - CPU/memory are read from cgroup files once a second by a tiny sampler that exits with its container and is
#     stopped after every test. The report shows how much CPU anything *other* than the gateway used on the
#     gateway host during each test, plus EC2 network-allowance drops (ENA counters), crashes and OOM kills.
set -euo pipefail
cd "$(dirname "$0")/.."

REGION=${AWS_REGION:-ap-southeast-2}
GW_TYPES=${GW_TYPES:-"c7g.xlarge c8g.xlarge c7i.xlarge"}
LOADGEN_TYPE=${LOADGEN_TYPE:-c7g.4xlarge}
GATEWAYS=${GATEWAYS:-"agentgateway bifrost agentrouter litellm"}
SCENARIOS=${SCENARIOS:-"lin overhead realistic largeprompt anthropic"}
OVERHEAD_RATES=${OVERHEAD_RATES:-"500 2000 5000"}
REALISTIC_RATES=${REALISTIC_RATES:-"200 500 1000 2000"}
ANTHROPIC_RATES=${ANTHROPIC_RATES:-2000}
ANTHROPIC_REALISTIC_RATES=${ANTHROPIC_REALISTIC_RATES:-"200 500 1000 2000"}
DURATION=${DURATION:-60s}
WARMUP=${WARMUP:-10s}
PARALLEL=${PARALLEL:-1}
HEADLINE_REPEATS=${HEADLINE_REPEATS:-3}   # repeats for the headline tests (lin, top overhead rate, top realistic rate)
KEEP=${KEEP:-0}
AR_TUNED=${AR_TUNED:-1}
# Key every request carries. Gateways without auth ignore it. Set it (and LITELLM_MASTER_KEY to the same value)
# to test LiteLLM's Rust front door, which only admits requests carrying the master key: see README.
BENCH_KEY=${BENCH_KEY:-${LITELLM_MASTER_KEY:-bench-key}}
QUICK=${QUICK:-0}
if [[ "$QUICK" == "1" ]]; then
  GW_TYPES=${QUICK_TYPES:-c8g.xlarge}; DURATION=10s; WARMUP=3s; HEADLINE_REPEATS=1
  OVERHEAD_RATES="500 2000"; REALISTIC_RATES="200"
fi
WARMUP_S=${WARMUP%s}
DURATION_S=${DURATION%s}

awsr() { aws --region "$REGION" "$@"; }

# ---------- cleanup mode ----------
if [[ "${1:-}" == "cleanup" ]]; then
  run=${2:-}
  filt=(Name=tag:Purpose,Values=gateway-benchmarks Name=instance-state-name,Values=pending,running,stopping,stopped)
  [[ -n "$run" ]] && filt+=(Name=tag:Run,Values="$run")
  [[ -z "$run" ]] && echo "No run name given: deleting leftovers from ALL benchmark runs (including any still running)."
  ids=$(awsr ec2 describe-instances --filters "${filt[@]}" --query 'Reservations[].Instances[].InstanceId' --output text)
  if [[ -n "$ids" ]]; then
    echo "Terminating: $ids"; awsr ec2 terminate-instances --instance-ids $ids >/dev/null
    awsr ec2 wait instance-terminated --instance-ids $ids
  else
    echo "No benchmark instances running"
  fi
  pat=${run:-gwbench-*}
  for sg in $(awsr ec2 describe-security-groups --filters "Name=group-name,Values=$pat" --query 'SecurityGroups[].GroupId' --output text); do
    echo "Deleting security group $sg"; awsr ec2 delete-security-group --group-id "$sg" || true
  done
  for k in $(awsr ec2 describe-key-pairs --filters "Name=key-name,Values=$pat" --query 'KeyPairs[].KeyName' --output text); do
    echo "Deleting key pair $k"; awsr ec2 delete-key-pair --key-name "$k" || true
  done
  echo "Cleanup complete"; exit 0
fi

TAG=gwbench-$(date +%Y%m%d-%H%M%S)
OUTDIR=results/ec2-${TAG#gwbench-}
mkdir -p "$OUTDIR/timeseries" "$OUTDIR/histograms" "$OUTDIR/gwlogs"
KEY="$OUTDIR/key.pem"

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }

# Sydney on-demand Linux USD/hr (Nov 2026). Override: PRICE_OVERRIDE="type=price ..."
price_of() {
  local t=$1 kv
  for kv in ${PRICE_OVERRIDE:-}; do [[ "${kv%%=*}" == "$t" ]] && { echo "${kv##*=}"; return; }; done
  case $t in
    c7g.xlarge) echo 0.1887;; c8g.xlarge) echo 0.2076;; c7i.xlarge) echo 0.2331;;
    c7a.xlarge) echo 0.2603;; c6a.xlarge) echo 0.1998;; c6i.xlarge) echo 0.2220;;
    c7g.4xlarge) echo 0.7549;; c7g.8xlarge) echo 1.5098;;
    c8g.2xlarge) echo 0.4152;; c8g.4xlarge) echo 0.8304;; *) echo "";;
  esac
}

# gateway -> port ; (gateway, api) -> path and model
port_of() { case $1 in agentgateway) echo 3000;; bifrost) echo 8080;; litellm) echo 4000;; agentrouter) echo 1975;; direct) echo 8000;; esac; }
path_of() { # gateway api
  if [[ "$2" == "anthropic" ]]; then
    case $1 in bifrost) echo /anthropic/v1/messages;; *) echo /v1/messages;; esac
  else echo /v1/chat/completions; fi
}
model_of() { # gateway api
  # Bifrost needs the provider prefix on its Anthropic route ("could not auto resolve a provider" otherwise)
  if [[ "$2" == "anthropic" ]]; then [[ "$1" == bifrost ]] && echo anthropic/claude-mock || echo claude-mock
  else case $1 in bifrost) echo openai/gpt-4o-mini;; *) echo gpt-4o-mini;; esac; fi
}

# scenario -> mock env / api / loads / bench args
mock_env_of() {
  case $1 in
    lin|linanthropic) echo "LATENCY_MS=0 RESP_BYTES=1024";;
    realistic|realisticanthropic) echo "LATENCY_MIN_MS=500 LATENCY_MAX_MS=5000 TTFT_FRACTION=0.2 STREAM_CHUNKS=50 RESP_BYTES=2048 ERROR_RATE=0.01";;
    *)         echo "LATENCY_MS=60 RESP_BYTES=1024";;
  esac
}
api_of()   { [[ "$1" == *anthropic ]] && echo anthropic || echo openai; }
loads_of() {
  case $1 in
    lin|linanthropic) echo "max 3000";; overhead) echo "$OVERHEAD_RATES";; realistic) echo "$REALISTIC_RATES";;
    largeprompt) echo 1000;; anthropic) echo "$ANTHROPIC_RATES";; realisticanthropic) echo "$ANTHROPIC_REALISTIC_RATES";;
  esac
}
reps_of() { # scenario load -> how many times to run it
  local top
  case $1 in
    lin|linanthropic) echo "$HEADLINE_REPEATS"; return;;
    overhead) top=${OVERHEAD_RATES##* };;
    realistic) top=${REALISTIC_RATES##* };;
    realisticanthropic) top=${ANTHROPIC_REALISTIC_RATES##* };;
    *) echo 1; return;;
  esac
  [[ "$2" == "$top" ]] && echo "$HEADLINE_REPEATS" || echo 1
}
bench_args_of() { # scenario
  case $1 in
    overhead|anthropic) echo "-payload 1024";;
    realistic|realisticanthropic) echo "-payload 8192 -stream";;
    largeprompt)        echo "-payload 65536";;
  esac
}

SSH_OPTS=(-i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=10 -o ServerAliveInterval=15)
rsh() { local ip=$1; shift; ssh "${SSH_OPTS[@]}" "ec2-user@$ip" "$@"; }

INSTANCE_IDS=() SG_ID="" KEY_CREATED=0 CLEANED=0 PIDS=()
cleanup() {
  local rc=$?
  [[ "$CLEANED" == "1" ]] && exit $rc
  CLEANED=1
  trap - EXIT INT TERM
  for p in "${PIDS[@]:-}"; do [[ -n "$p" ]] && kill "$p" 2>/dev/null || true; done
  if [[ "$KEEP" == "1" ]]; then
    log "KEEP=1: leaving instances running: ${INSTANCE_IDS[*]:-none}. Delete with: ./ec2/benchmark-ec2.sh cleanup $TAG"
    exit $rc
  fi
  log "Cleaning up AWS resources for $TAG"
  if (( ${#INSTANCE_IDS[@]} )); then
    awsr ec2 terminate-instances --instance-ids "${INSTANCE_IDS[@]}" >/dev/null || true
    awsr ec2 wait instance-terminated --instance-ids "${INSTANCE_IDS[@]}" || true
  fi
  [[ -n "$SG_ID" ]] && { awsr ec2 delete-security-group --group-id "$SG_ID" >/dev/null 2>&1 || true; }
  [[ "$KEY_CREATED" == "1" ]] && { awsr ec2 delete-key-pair --key-name "$TAG" >/dev/null 2>&1 || true; }
  log "Cleanup done"
  exit $rc
}
trap cleanup EXIT
trap 'echo; echo "Interrupted"; exit 130' INT TERM

command -v aws >/dev/null || { echo "aws CLI not found"; exit 1; }
log "AWS identity: $(awsr sts get-caller-identity --query Arn --output text)"
log "Run name: $TAG   (results in $OUTDIR)"
MYIP=$(curl -fsS https://checkip.amazonaws.com | tr -d '[:space:]')

arch_of() { awsr ec2 describe-instance-types --instance-types "$1" --query 'InstanceTypes[0].ProcessorInfo.SupportedArchitectures[0]' --output text; }
vcpu_of() { awsr ec2 describe-instance-types --instance-types "$1" --query 'InstanceTypes[0].VCpuInfo.DefaultVCpus' --output text; }

# ---------- vCPU quota check ----------
need=0; ngw=0
for t in $GW_TYPES; do need=$((need + $(vcpu_of "$t"))); ngw=$((ngw+1)); done
lgv=$(vcpu_of "$LOADGEN_TYPE")
if [[ "$PARALLEL" == "1" ]]; then need=$((need + ngw * lgv)); else need=$((need + lgv)); fi
quota=$(awsr service-quotas get-service-quota --service-code ec2 --quota-code L-1216C47A --query Quota.Value --output text 2>/dev/null || echo "")
inuse=$(awsr ec2 describe-instances --filters Name=instance-state-name,Values=pending,running \
         --query 'Reservations[].Instances[].[CpuOptions.CoreCount,CpuOptions.ThreadsPerCore]' --output text | awk '{s+=$1*$2} END{print s+0}')
if [[ -n "$quota" && "$quota" != "None" ]]; then
  quota=${quota%.*}
  log "vCPU quota (standard on-demand): $quota, in use: $inuse, this run needs: $need"
  if (( inuse + need > quota )); then
    echo "!! Not enough vCPU quota. Options: wait for other runs to finish, set PARALLEL=0 (one shared load generator),"
    echo "   test fewer types (GW_TYPES=...), or request an increase for quota L-1216C47A in Service Quotas."
    exit 1
  fi
fi

# ---------- network ----------
VPC=$(awsr ec2 describe-vpcs --filters Name=isDefault,Values=true --query 'Vpcs[0].VpcId' --output text)
[[ "$VPC" == "None" || -z "$VPC" ]] && { echo "No default VPC in $REGION"; exit 1; }
SUBNET="" AZ=""
for line in $(awsr ec2 describe-subnets --filters Name=vpc-id,Values="$VPC" Name=default-for-az,Values=true \
               --query 'Subnets[].[SubnetId,AvailabilityZone]' --output text | tr '\t' ','); do
  s=${line%%,*}; z=${line##*,}; ok=1
  for t in $GW_TYPES $LOADGEN_TYPE; do
    n=$(awsr ec2 describe-instance-type-offerings --location-type availability-zone \
          --filters Name=instance-type,Values="$t" Name=location,Values="$z" --query 'length(InstanceTypeOfferings)' --output text)
    [[ "$n" == "0" ]] && { ok=0; break; }
  done
  (( ok )) && { SUBNET=$s; AZ=$z; break; }
done
[[ -z "$SUBNET" ]] && { echo "No single AZ offers all of: $GW_TYPES $LOADGEN_TYPE"; exit 1; }
log "Using $VPC / $SUBNET ($AZ)"

SG_ID=$(awsr ec2 create-security-group --group-name "$TAG" --description "gateway benchmark (temporary)" --vpc-id "$VPC" --query GroupId --output text)
awsr ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 22 --cidr "$MYIP/32" >/dev/null
awsr ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol -1 --source-group "$SG_ID" >/dev/null
awsr ec2 create-key-pair --key-name "$TAG" --query KeyMaterial --output text >"$KEY"; KEY_CREATED=1
chmod 600 "$KEY"

# ---------- instances ----------
UD=$(mktemp)
cat >"$UD" <<'EOF'
#!/bin/bash
set -e
dnf install -y docker jq ethtool
systemctl enable --now docker
mkdir -p /usr/local/lib/docker/cli-plugins
curl -fsSL "https://github.com/docker/compose/releases/latest/download/docker-compose-linux-$(uname -m)" \
  -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose
cat >/etc/sysctl.d/99-gwbench.conf <<SYS
net.ipv4.ip_local_port_range = 1024 65000
net.core.somaxconn = 65535
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_max_syn_backlog = 65535
fs.file-max = 2097152
# Host networking: keep the gateways' and mock's listen ports out of the ephemeral range, so an outbound
# connection can never hold a port a gateway is about to bind ("Address already in use").
net.ipv4.ip_local_reserved_ports = 1064,1975,3000,4000,8000,8080,15000,15020,15021
SYS
sysctl --system >/dev/null
touch /var/tmp/gwbench-ready
EOF

ami_for() { awsr ssm get-parameter --name "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-$1" --query Parameter.Value --output text; }
launch() { # type role
  local t=$1 role=$2 arch ami
  arch=$(arch_of "$t"); ami=$(ami_for "$arch")
  awsr ec2 run-instances --instance-type "$t" --image-id "$ami" --key-name "$TAG" \
    --security-group-ids "$SG_ID" --subnet-id "$SUBNET" --user-data "file://$UD" \
    --block-device-mappings '[{"DeviceName":"/dev/xvda","Ebs":{"VolumeSize":30,"VolumeType":"gp3"}}]' \
    --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=$TAG-$role},{Key=Purpose,Value=gateway-benchmarks},{Key=Run,Value=$TAG}]" \
    --query 'Instances[0].InstanceId' --output text
}

TYPES=($GW_TYPES)
GW_IDS=() LG_IDS=()
log "Launching ${#TYPES[@]} gateway hosts ($GW_TYPES) and $([[ "$PARALLEL" == "1" ]] && echo "${#TYPES[@]} load generators" || echo "1 shared load generator") ($LOADGEN_TYPE)"
if [[ "$PARALLEL" != "1" ]]; then
  shared=$(launch "$LOADGEN_TYPE" loadgen); INSTANCE_IDS+=("$shared")
fi
for t in "${TYPES[@]}"; do
  id=$(launch "$t" "gw-$t"); GW_IDS+=("$id"); INSTANCE_IDS+=("$id")
  if [[ "$PARALLEL" == "1" ]]; then
    lid=$(launch "$LOADGEN_TYPE" "loadgen-for-$t"); LG_IDS+=("$lid"); INSTANCE_IDS+=("$lid")
  else
    LG_IDS+=("$shared")
  fi
done
awsr ec2 wait instance-running --instance-ids "${INSTANCE_IDS[@]}"

pub_ip()  { awsr ec2 describe-instances --instance-ids "$1" --query 'Reservations[0].Instances[0].PublicIpAddress' --output text; }
priv_ip() { awsr ec2 describe-instances --instance-ids "$1" --query 'Reservations[0].Instances[0].PrivateIpAddress' --output text; }
wait_ready() { local i; for i in $(seq 1 90); do rsh "$1" test -f /var/tmp/gwbench-ready 2>/dev/null && return 0; sleep 5; done; echo "host $1 never became ready"; return 1; }
ship_kit() {
  COPYFILE_DISABLE=1 tar czf - --no-xattrs --exclude results --exclude 'bifrost/data/*.db*' --exclude 'bifrost/data/logs' --exclude ec2 . \
    | rsh "$1" 'rm -rf kit && mkdir kit && tar xzf - -C kit --warning=no-unknown-keyword && chmod -R a+rX kit && chmod -R a+w kit/bifrost/data kit/bifrost/data-highconc'
}
plat() { [[ "$1" == "arm64" ]] && echo linux/arm64 || echo linux/amd64; }

# Sampler lines: epoch cpu% mem_bytes host_cpu%. Only samples inside the measured window [from,to] count.
# Output: avg_cpu peak_cpu avg_mem_MiB peak_mem_MiB avg_other_cpu (host CPU not used by this container)
STATS_AWK='NF<4{next} $1<from||$1>to{next} {c+=$2; if($2+0>pc)pc=$2+0; m=$3/1048576; ms+=m; if(m>pm)pm=m; o=$4-$2; if(o<0)o=0; os+=o; n++}
  END{ if(n==0) print "- - - - -"; else printf "%.0f %.0f %.0f %.0f %.0f\n", c/n, pc, ms/n, pm, os/n }'
samp_start() { # ip container-id tag
  # Run the sampler as a transient systemd unit: it returns at once, does not depend on the SSH session
  # (a backgrounded "sudo nohup" can die with the session), and is stopped by name in samp_stop.
  rsh "$1" "sudo mkdir -p /tmp/samp && sudo systemd-run --quiet --collect --unit='samp-$3' /bin/bash /home/ec2-user/kit/tools/sampler.sh $2 /tmp/samp/$3.txt" </dev/null || echo "!! could not start sampler $3 on $1"
}
samp_stop() { # ip tag localfile   (stops the sampler for this tag only, then copies its file)
  # Two separate commands: if the kill and the cat share one command line, "pkill -f" matches the cat's path
  # in its own parent shell and kills it, so nothing is copied back.
  rsh "$1" "sudo systemctl stop 'samp-$2' 2>/dev/null; sudo pkill -f '[/]tmp/samp/$2.txt'; sleep 0.2" </dev/null >/dev/null 2>&1 || true
  rsh "$1" "sudo cat /tmp/samp/$2.txt 2>/dev/null; sudo rm -f /tmp/samp/$2.txt" </dev/null >"$3" 2>/dev/null || true
}
ena_sum() { # ip -> sum of EC2 network allowance-exceeded counters (packets dropped or queued by the ENA limits)
  rsh "$1" "dev=\$(ip route get 1.1.1.1 | awk '{for(i=1;i<=NF;i++) if(\$i==\"dev\") print \$(i+1)}'); sudo ethtool -S \$dev 2>/dev/null | awk '/allowance_exceeded/{s+=\$2} END{print s+0}'" </dev/null 2>/dev/null || echo 0
}

# Gateway order for host index i: rotated, so no gateway always runs first or last.
rotate() { local -a a=($GATEWAYS); local n=${#a[@]} j out=""; for ((j=0;j<n;j++)); do out+="${a[$(( (j+$1) % n ))]} "; done; echo "$out"; }

# ---------- one gateway-host / load-generator pair ----------
run_pair() { # index
  local i=$1 t=${TYPES[$1]}
  local gid=${GW_IDS[$1]} lid=${LG_IDS[$1]}
  local gip gpriv lip lpriv arch vcpu price lgarch
  gip=$(pub_ip "$gid"); gpriv=$(priv_ip "$gid"); lip=$(pub_ip "$lid"); lpriv=$(priv_ip "$lid")
  arch=$(arch_of "$t"); vcpu=$(vcpu_of "$t"); price=$(price_of "$t"); lgarch=$(arch_of "$LOADGEN_TYPE")
  local raw="$OUTDIR/raw-$t.tsv" lgv; lgv=$(vcpu_of "$LOADGEN_TYPE")
  : >"$raw"
  echo "[$t] gateway host $gip ($arch, $vcpu vCPU, \$$price/hr); load generator $lip"

  # load generator: kit, tools image, fortio (only once if shared)
  wait_ready "$lip"
  if [[ "$PARALLEL" == "1" || "$i" == "0" ]]; then
    ship_kit "$lip"
    printf 'services:\n  mock:\n    network_mode: host\n    ports: !reset []\n' | rsh "$lip" "cat > kit/lg-override.yml"
    rsh "$lip" "cd kit && sudo DOCKER_BUILDKIT=0 docker build -q -t gwbench-tools:local . >/dev/null && sudo docker pull -q fortio/fortio:latest >/dev/null"
  else
    for k in $(seq 1 120); do rsh "$lip" 'sudo docker image inspect fortio/fortio:latest >/dev/null 2>&1' && break; sleep 5; done
  fi
  local LGDC="cd kit && sudo env PLATFORM=$(plat "$lgarch") MOCK_CPUS=$lgv"

  # gateway host
  wait_ready "$gip"; ship_kit "$gip"
  # Host networking: no Docker NAT or userland proxy between the network and the gateway.
  local svc
  { echo "services:"
    for svc in agentgateway bifrost litellm agentrouter; do
      printf '  %s:\n    network_mode: host\n    ports: !reset []\n    extra_hosts: ["mock:%s"]\n' "$svc" "$lpriv"
    done; } | rsh "$gip" "cat > kit/ec2-override.yml"
  local memg; memg=${GW_MEM_GIB:-$(awk -v v="$vcpu" -v p="${GW_MEM_PER_VCPU:-0}" 'BEGIN{print (p>0 ? v*p : 6)}')}
  local memmib; memmib=$(awk -v g="$memg" 'BEGIN{printf "%d", g*1024}')
  local DC="cd kit && sudo PLATFORM=$(plat "$arch") GW_CPUS=$vcpu GW_MEM=${memmib}m BIFROST_GOMEMLIMIT=$((memmib*9/10))MiB LITELLM_WORKERS=$vcpu LITELLM_IMAGE=${LITELLM_IMAGE:-ghcr.io/berriai/litellm@sha256:83ead050a8e93842f3468a6cad3c43a0abb267915cdc84a0db8354cfd42dfd7c} ${AGW_IMAGE:+AGW_IMAGE=$AGW_IMAGE} ${BIFROST_IMAGE:+BIFROST_IMAGE=$BIFROST_IMAGE} ${BIFROST_DATA:+BIFROST_DATA=$BIFROST_DATA} ${AR_IMAGE:+AR_IMAGE=$AR_IMAGE} LITELLM_RUST_FIRST=${LITELLM_RUST_FIRST:-} ${LITELLM_MASTER_KEY:+LITELLM_MASTER_KEY=$LITELLM_MASTER_KEY} LITELLM_CONFIG=${LITELLM_CONFIG:-./litellm/config.yaml} docker compose -f docker-compose.yml -f ec2-override.yml --profile litellm"
  echo "[$t] pulling gateway images"
  rsh "$gip" "$DC pull -q $GATEWAYS" >/dev/null 2>&1

  # Agent Router: same config as its built-in default, plus an Envoy Gateway BackendTrafficPolicy that lifts the
  # circuit-breaker limits (Envoy default: 1024 connections / pending / parallel requests per backend).
  local ar_cfg="-" DC_AR="$DC"
  if [[ " $GATEWAYS " == *" agentrouter "* ]]; then
    ar_cfg=default
    if [[ "$AR_TUNED" == "2" && -f agentrouter/config-extproc.yaml ]]; then
      printf 'services:\n  agentrouter:\n    command: ["run", "/aigw/config.yaml"]\n    volumes: ["./agentrouter/config-extproc.yaml:/aigw/config.yaml:ro"]\n' | rsh "$gip" "cat > kit/ar-tuned.yml"
      ar_cfg=extproc; DC_AR="$DC -f ar-tuned.yml"
      echo "[$t] agentrouter: agentrouter/config-extproc.yaml (raised limits, including its ai-gateway-extproc-uds cluster)"
    elif [[ "$AR_TUNED" != "0" && -f agentrouter/config-tuned.yaml ]]; then
      printf 'services:\n  agentrouter:\n    command: ["run", "/aigw/config.yaml"]\n    volumes: ["./agentrouter/config-tuned.yaml:/aigw/config.yaml:ro"]\n' | rsh "$gip" "cat > kit/ar-tuned.yml"
      ar_cfg=tuned; DC_AR="$DC -f ar-tuned.yml"
      echo "[$t] agentrouter: agentrouter/config-tuned.yaml (its default routing plus raised circuit-breaker limits)"
    fi
  fi

  # environment record
  {
    echo "## $t"
    echo "- Gateway host: $t, $arch, $vcpu vCPU, US\$$price/hr; kernel $(rsh "$gip" uname -r); $(rsh "$gip" 'sudo docker version --format "Docker {{.Server.Version}}"')"
    echo "- Load generator: $LOADGEN_TYPE ($lgarch, $lgv vCPU)$([[ "$PARALLEL" == "1" ]] && echo ", dedicated to this host" || echo ", shared")"
    for img in $(rsh "$gip" "$DC config --images $GATEWAYS" 2>/dev/null); do
      [[ "$img" == *:local ]] && continue
      echo "- \`$img\` -> \`$(rsh "$gip" "sudo docker image inspect --format '{{index .RepoDigests 0}} (version label: {{index .Config.Labels \"org.opencontainers.image.version\"}})' $img" 2>/dev/null || echo unknown)\`"
    done
    echo
  } >"$OUTDIR/env-$t.md"

  local AUTHH s g L mock_env api margs url model port path cid mcid line rid st ms GDC hc healthy gstate ena0 ena1 t0 from to hdrs lver
  for s in $SCENARIOS; do
    mock_env=$(mock_env_of "$s"); api=$(api_of "$s"); margs=$(bench_args_of "$s")
    if [[ "$api" == anthropic ]]; then AUTHH="-H 'x-api-key: $BENCH_KEY' -H 'anthropic-version: 2023-06-01'"; else AUTHH="-H 'Authorization: Bearer $BENCH_KEY'"; fi
    echo "[$t] scenario $s: mock $mock_env"
    rsh "$lip" "$LGDC $mock_env docker compose -f docker-compose.yml -f lg-override.yml up -d --no-build --force-recreate mock" >/dev/null 2>&1
    rsh "$lip" 'for k in $(seq 1 30); do curl -fs localhost:8000/healthz >/dev/null && exit 0; sleep 1; done; exit 1'
    mcid=$(rsh "$lip" "cd kit && sudo docker compose ps -q mock")

    for g in direct $(rotate "$i"); do
      GDC=$DC; [[ "$g" == agentrouter ]] && GDC=$DC_AR
      [[ "$api" == "anthropic" && "$g" == "agentrouter" ]] && continue
      path=$(path_of "$g" "$api"); model=$(model_of "$g" "$api"); port=$(port_of "$g")
      if [[ "$g" == "direct" ]]; then url="http://$lpriv:8000$path"; else url="http://$gpriv:$port$path"; fi
      for L in $(loads_of "$s"); do
      for rep in $(seq 1 "$(reps_of "$s" "$L")"); do
          rid="$t-$g-$s-$L-r$rep"
          cid=""; rust="-"
          if [[ "$g" != "direct" ]]; then
            rsh "$gip" "$GDC up -d --no-deps --force-recreate $g" >/dev/null 2>&1
            local hb
            if [[ "$api" == "anthropic" ]]; then hb="{\\\"model\\\":\\\"$model\\\",\\\"max_tokens\\\":16,\\\"messages\\\":[{\\\"role\\\":\\\"user\\\",\\\"content\\\":\\\"hi\\\"}]}"
            else hb="{\\\"model\\\":\\\"$model\\\",\\\"messages\\\":[{\\\"role\\\":\\\"user\\\",\\\"content\\\":\\\"hi\\\"}]}"; fi
            hc="for k in \$(seq 1 90); do c=\$(curl -s -o /tmp/hc -w '%{http_code}' -H 'Content-Type: application/json' $AUTHH -d \"$hb\" localhost:$port$path); [ \"\$c\" = 200 ] && exit 0; sleep 2; done; echo \"last status \$c: \$(head -c 300 /tmp/hc)\"; exit 1"
            healthy=0; rsh "$gip" "$hc" && healthy=1
            if (( !healthy )) && [[ "$g" == agentrouter && "$ar_cfg" == extproc ]]; then
              # aigw's embedded control plane occasionally fails to push config on first start: retry before falling back
              for k in 1 2; do
                echo "[$t] agentrouter (extproc config) not ready; restarting it (attempt $k of 2)"
                rsh "$gip" "$GDC up -d --no-deps --force-recreate $g" >/dev/null 2>&1
                rsh "$gip" "$hc" && { healthy=1; break; }
              done
            fi
            if (( !healthy )) && [[ "$g" == agentrouter && "$ar_cfg" == extproc ]]; then
              echo "[$t] !! agentrouter did not answer with the extproc runtime limits; falling back to the tuned config. Logs:"
              rsh "$gip" "$GDC logs --tail 30 $g" || true
              printf 'services:\n  agentrouter:\n    command: ["run", "/aigw/config.yaml"]\n    volumes: ["./agentrouter/config-tuned.yaml:/aigw/config.yaml:ro"]\n' | rsh "$gip" "cat > kit/ar-tuned.yml"
              ar_cfg=tuned-fallback
              rsh "$gip" "$GDC up -d --no-deps --force-recreate $g" >/dev/null 2>&1
              rsh "$gip" "$hc" && healthy=1
            fi
            if (( !healthy )) && [[ "$g" == agentrouter && "$ar_cfg" == tuned* ]]; then
              echo "[$t] !! agentrouter did not answer with the raised circuit-breaker limits; falling back to its default config. Logs:"
              rsh "$gip" "$GDC logs --tail 20 $g" || true
              ar_cfg=default-fallback; DC_AR=$DC; GDC=$DC
              rsh "$gip" "$GDC up -d --no-deps --force-recreate $g" >/dev/null 2>&1
              rsh "$gip" "$hc" && healthy=1
            fi
            if (( !healthy )); then
              echo "[$t] !! $g not answering $s requests; skipping. Logs:"; rsh "$gip" "$GDC logs --tail 20 $g" || true
              continue
            fi
            cid=$(rsh "$gip" "$GDC ps -q $g")
            if [[ "$g" == agentrouter ]]; then
              # Evidence of the limits Envoy is actually using: its runtime and the extproc cluster's stats.
              # (aigw runs Envoy with host networking; find its admin port from the listening sockets.)
              rsh "$gip" 'for ap in $(sudo ss -ltnpH 2>/dev/null | grep -i envoy | grep -o "127.0.0.1:[0-9]*" | cut -d: -f2 | sort -u) 19000; do
                  curl -fs "localhost:$ap/ready" >/dev/null 2>&1 || continue
                  echo "admin port $ap"; echo "--- runtime (circuit_breakers keys)"; curl -s "localhost:$ap/runtime" | grep -A3 circuit_breakers || echo "(none)"
                  echo "--- extproc cluster thresholds"; curl -s "localhost:$ap/clusters" | grep -i "extproc" | grep -i "max_\|priority" | head -20
                  echo "--- extproc overflow counters"; curl -s "localhost:$ap/stats" | grep -i "extproc" | grep -i "overflow\|remaining\|cx_open\|rq_open" | head -20
                  break; done' >"$OUTDIR/gwlogs/$rid.envoy-limits.txt" 2>&1 || true
            fi
            if [[ "$g" == "litellm" ]]; then
              hdrs=$(rsh "$gip" "curl -s -D - -o /dev/null -H 'Content-Type: application/json' $AUTHH -d \"$hb\" localhost:$port$path | tr -d '\r'" 2>/dev/null || true)
              rust=$(awk 'tolower($1)=="x-litellm-rust:"{print $2}' <<<"$hdrs"); lver=$(awk 'tolower($1)=="x-litellm-version:"{print $2}' <<<"$hdrs")
              grep -q 'LiteLLM reported version' "$OUTDIR/env-$t.md" || echo "- LiteLLM reported version (x-litellm-version header): ${lver:-not reported}" >>"$OUTDIR/env-$t.md"
              [[ "$rust" == "true" ]] && rust=rust || rust=python
              echo "[$t] litellm $s served by: $rust (x-litellm-rust header)"
            fi
          fi
          # samplers
          [[ -n "$cid" ]] && samp_start "$gip" "$cid" "$rid.gateway"
          samp_start "$lip" "$mcid" "$rid.mock"
          ena0=$(( $(ena_sum "$gip") + $(ena_sum "$lip") ))
          t0=$(rsh "$lip" date +%s)
          # measured window in sampler time: skip container start (~1 s) and the warm-up; lin has no warm-up
          if [[ "$s" == lin* ]]; then from=$((t0 + 2)); to=$((t0 + 600)); else from=$((t0 + 1 + WARMUP_S)); to=$((from + DURATION_S)); fi
          echo "[$t] $g $s load=$L ..."
          if [[ "$s" == lin* ]]; then
            local qps=0 dur=3s; [[ "$L" != "max" ]] && { qps=$L; dur=30s; }
            line=$(rsh "$lip" "mkdir -p /tmp/f && chmod 777 /tmp/f && sudo docker run --rm --entrypoint bench gwbench-tools:local -print-body -api $api -payload 1024 -model '$model' > /tmp/f/body.json \
              && sudo docker run --rm --network host --ulimit nofile=1048576:1048576 -v /tmp/f:/f fortio/fortio:latest load -quiet -c 32 -qps $qps -t $dur -r 0.0001 \
                   -payload-file /f/body.json -content-type application/json $AUTHH -p 50,90,99 -json /f/out.json '$url' >/dev/null 2>&1; \
              jq -r --arg n '$g' --arg l '$L' '.DurationHistogram as \$h | (.RetCodes // {}) as \$rc | (\$rc[\"200\"] // 0) as \$ok | \$h.Count as \$tot
                | ([\$rc|to_entries[]|select(.key|startswith(\"5\"))|.value]|add // 0) as \$e5 | (\$rc[\"429\"] // 0) as \$e4
                | [\$n,\$l,\$ok,(\$tot-\$ok),((.ActualQPS*(\$ok/(if \$tot==0 then 1 else \$tot end)))|floor),(\$h.Avg*1000),(\$h.Percentiles[0].Value*1000),(\$h.Percentiles[1].Value*1000),(\$h.Percentiles[2].Value*1000),(\$h.Max*1000),(if \$tot>0 then 100*\$ok/\$tot else 0 end),\"-\",\"-\",\$e4,\$e5,(\$tot-\$ok-\$e4-\$e5),32] | @tsv' /tmp/f/out.json" 2>>"$OUTDIR/bench-errors-$t.txt") || line=""
          else
            line=$(rsh "$lip" "mkdir -p /tmp/h && chmod 777 /tmp/h && rm -f /tmp/h/out.json && sudo docker run --rm --network host --ulimit nofile=1048576:1048576 -v /tmp/h:/h --entrypoint bench gwbench-tools:local \
              -name '$g' -url '$url' -model '$model' -api $api -rate $L -d $DURATION -warmup $WARMUP $margs -key '$BENCH_KEY' -hist-out /h/out.json" 2>>"$OUTDIR/bench-errors-$t.txt" | tail -1) || line=""
            rsh "$lip" "cat /tmp/h/out.json" >"$OUTDIR/histograms/$rid.json" 2>/dev/null || true
          fi
          [[ "$s" == lin* ]] && { rsh "$lip" "cat /tmp/f/out.json" >"$OUTDIR/histograms/$rid.fortio.json" 2>/dev/null || true; }
          [[ -n "$cid" ]] && samp_stop "$gip" "$rid.gateway" "$OUTDIR/timeseries/$rid.gateway.txt"
          samp_stop "$lip" "$rid.mock" "$OUTDIR/timeseries/$rid.mock.txt"
          ena1=$(( $(ena_sum "$gip") + $(ena_sum "$lip") ))
          gstate="-"
          if [[ -n "$cid" ]]; then
            gstate=$(rsh "$gip" "sudo docker inspect -f '{{.State.Running}} {{.State.OOMKilled}} {{.State.ExitCode}} {{.RestartCount}}' $cid" 2>/dev/null \
              | awk '{ if ($2=="true") print "oom"; else if ($1!="true") print "exited:"$3; else if ($4+0>0) print "restarted"; else print "ok" }')
            [[ -z "$gstate" ]] && gstate=unknown
            { echo "=== first 150 lines (startup) ==="; rsh "$gip" "sudo docker logs $cid 2>&1 | head -150"; echo "=== last 300 lines ==="; rsh "$gip" "sudo docker logs --tail 300 $cid 2>&1"; } >"$OUTDIR/gwlogs/$rid.log" 2>&1 || true
            if [[ "$g" == agentrouter ]]; then   # after the test: did any cluster hit a circuit breaker?
              rsh "$gip" 'for ap in $(sudo ss -ltnpH 2>/dev/null | grep -i envoy | grep -o "127.0.0.1:[0-9]*" | cut -d: -f2 | sort -u) 19000; do
                  curl -fs "localhost:$ap/ready" >/dev/null 2>&1 || continue
                  echo "--- after the test: circuit-breaker overflows by cluster"; curl -s "localhost:$ap/stats" | grep -E "upstream_(rq_pending|rq|cx)_overflow|_overflow:" | grep -v ": 0$" || echo "(no overflows)"
                  break; done' >>"$OUTDIR/gwlogs/$rid.envoy-limits.txt" 2>&1 || true
            fi
            # LiteLLM: which server answered. Its Rust gateway logs each request as litellm_gateway request_log;
            # its Python server logs uvicorn "POST" lines. (The x-litellm-rust header is not reliable across versions.)
            if [[ "$g" == litellm ]]; then
              local nrs npy; nrs=$(rsh "$gip" "sudo docker logs --since 30s $cid 2>&1 | grep -c 'litellm_gateway::middleware::request_log'" || true); nrs=${nrs:-0}
              npy=$(rsh "$gip" "sudo docker logs --since 30s $cid 2>&1 | grep -c 'POST /v1/'" || true); npy=${npy:-0}
              if (( nrs > 0 && npy == 0 )); then rust=rust-gateway; elif (( nrs > 0 )); then rust=mixed; else [[ "$rust" == rust ]] || rust=python-server; fi
              echo "[$t] litellm $s $L answered by: $rust (last 30 s of logs: rust-gateway $nrs, python $npy)"
            fi
          fi
          if [[ -z "$line" ]]; then echo "[$t] !! no result for $rid"; continue; fi
          if [[ -n "$cid" ]]; then st=$(awk -v from="$from" -v to="$to" "$STATS_AWK" "$OUTDIR/timeseries/$rid.gateway.txt"); else st="- - - - -"; fi
          [[ -n "$cid" && "$st" == "- - - - -" ]] && echo "[$t] !! no CPU/memory samples for $rid (sampler file: $(wc -l <"$OUTDIR/timeseries/$rid.gateway.txt" | tr -d ' ') lines)"
          ms=$(awk -v from="$from" -v to="$to" "$STATS_AWK" "$OUTDIR/timeseries/$rid.mock.txt")
          local n l req err rps mean p50 p90 p99 max succ tf50 tf99 e4 e5 eo pk ga gp gma gmp go ma mp _x _y _z gcfg
          read -r n l req err rps mean p50 p90 p99 max succ tf50 tf99 e4 e5 eo pk <<<"$line"
          read -r ga gp gma gmp go <<<"$st"
          read -r ma mp _x _y _z <<<"$ms"
          gcfg="-"; [[ "$g" == agentrouter ]] && gcfg=$ar_cfg
          printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
            "$t" "$arch" "${price:--}" "$g" "$s" "$([[ "$s" == lin* ]] && echo fortio || echo bench)" "$L" "$req" "$err" "$rps" "$mean" "$p50" "$p90" "$p99" "$max" "$succ" \
            "$tf50" "$tf99" "$e4" "$e5" "$eo" "$pk" "$ga" "$gp" "$gma" "$gmp" "$ma" "$mp" "$rust" "$rep" "$gstate" "$go" "$((ena1 - ena0))" "$gcfg" >>"$raw"
          printf '[%s] %s %s load=%s rep=%s: rps=%s p50=%.2fms p99=%.2fms success=%s%% gw cpu avg/peak=%s/%s%% mem peak=%sMiB state=%s other-cpu=%s%% ena=%s\n' \
            "$t" "$g" "$s" "$L" "$rep" "$rps" "$p50" "$p99" "$succ" "$ga" "$gp" "$gmp" "$gstate" "$go" "$((ena1 - ena0))"
      done
      done
      [[ "$g" != "direct" ]] && { rsh "$gip" "$GDC stop $g" >/dev/null 2>&1 || true; }
    done
  done
  {
    echo "- Agent Router circuit-breaker config: $ar_cfg (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536 towards the model; extproc = the same, plus 65536 on its ai-gateway-extproc-uds cluster through Envoy runtime keys)"
    echo "- fortio: \`$(rsh "$lip" "sudo docker image inspect --format '{{index .RepoDigests 0}}' fortio/fortio:latest" 2>/dev/null || echo unknown)\`"
    echo "- Gateway order on this host: $(rotate "$i")"
    echo
  } >>"$OUTDIR/env-$t.md"
  for h in "$gip" "$lip"; do rsh "$h" "sudo systemctl stop 'samp-$t-*' 2>/dev/null; sudo pkill -f '[/]tmp/samp/'" || true; done
  echo "[$t] done"
}

# ---------- run all pairs ----------
log "Running $(echo $SCENARIOS | wc -w | tr -d ' ') scenarios x $(echo $GATEWAYS | wc -w | tr -d ' ') gateways on ${#TYPES[@]} hosts $([[ "$PARALLEL" == "1" ]] && echo "in parallel" || echo "one after another")"
if [[ "$PARALLEL" == "1" ]]; then
  for i in "${!TYPES[@]}"; do
    ( run_pair "$i" ) >"$OUTDIR/log-${TYPES[$i]}.txt" 2>&1 &
    PIDS+=($!)
  done
  while :; do
    alive=0
    for p in "${PIDS[@]}"; do kill -0 "$p" 2>/dev/null && alive=$((alive+1)); done
    for t in "${TYPES[@]}"; do printf '   %-12s %s\n' "$t" "$(tail -1 "$OUTDIR/log-$t.txt" 2>/dev/null | cut -c1-110)"; done
    (( alive == 0 )) && break
    sleep 60
  done
  failed=""
  for i in "${!TYPES[@]}"; do wait "${PIDS[$i]}" || failed+=" ${TYPES[$i]}"; done
  [[ -n "$failed" ]] && echo "!! These hosts did not finish cleanly:$failed (see $OUTDIR/log-<type>.txt)"
else
  for i in "${!TYPES[@]}"; do run_pair "$i" 2>&1 | tee "$OUTDIR/log-${TYPES[$i]}.txt"; done
fi
PIDS=()

# ---------- report ----------
RAW="$OUTDIR/raw.tsv"
printf 'host\tarch\tprice_hr\tgateway\tscenario\ttool\tload\trequests\terrors\trps\tmean\tp50\tp90\tp99\tmax\tsuccess\tttfb_p50\tttfb_p99\terr_429\terr_5xx\terr_other\tpeak_inflight\tgw_avg_cpu\tgw_peak_cpu\tgw_avg_mem_mib\tgw_peak_mem_mib\tmock_avg_cpu\tmock_peak_cpu\tlitellm_path\trep\tgw_state\thost_other_cpu\tena_exceeded\tgw_config\n' >"$RAW"
cat "$OUTDIR"/raw-*.tsv >>"$RAW" 2>/dev/null || true
cat "$OUTDIR"/env-*.md >"$OUTDIR/environment.md" 2>/dev/null || true

OUT="$OUTDIR/results.md"
{
  echo "# Gateway benchmark on EC2 ($REGION, $AZ) ${TAG#gwbench-}"
  echo
  echo "Each gateway runs alone, in a fresh container with host networking, on its host (same CPU, memory and open-file limits for all). Gateway order is rotated per host. Load generator and mock LLM run on a separate $LOADGEN_TYPE in the same AZ."
  echo "Overhead = gateway minus the direct-to-mock baseline at the same load on the same pair (it also includes two in-AZ network round trips that the baseline does not have: load generator to gateway host, and gateway host back to the mock; typically 0.1-0.3 ms in total, the same for every gateway)."
  echo "CPU % is per core (100% = one vCPU), averaged over the measured window only (warm-up excluded). Exact images and hardware: environment.md. Per-second CPU/memory: timeseries/. Latency histograms: histograms/. Gateway logs: gwlogs/."
  echo
  if grep -q $'\tlin' "$RAW"; then
    echo "## Lin Sun's method (fortio, 32 connections, instant mock, 1 KB)"
    echo
    echo "| Host | Gateway | Test | Throughput (req/s) | p50 ms | p90 ms | p99 ms | Success % | Avg CPU % | Peak CPU % | Avg mem MiB | Peak mem MiB | Notes |"
    echo "|---|---|---|---|---|---|---|---|---|---|---|---|---|"
    awk -F'\t' 'function note(st,cf,  x){ x=""; if(st=="oom")x="crashed: out of memory"; else if(st ~ /^exited/)x="crashed ("st")"; else if(st=="restarted")x="restarted"; if(cf!="-"&&cf!=""){ x=x (x==""?"":"; ") "config: " cf } return (x==""?"-":x) }
      NR>1 && ($5=="lin"||$5=="linanthropic") && $30=="1" { test=($7=="max")?"max, 3 s":$7" QPS, 30 s"; if($5=="linanthropic") test=test", /v1/messages";
      printf "| %s | %s | %s | %s | %.2f | %.2f | %.2f | %.2f | %s | %s | %s | %s | %s |\n",$1,$4,test,$10,$12,$13,$14,$16,$23,$24,$25,$26,note($31,$34) }' "$RAW"
    echo
  fi
  for s in overhead largeprompt anthropic; do
    grep -q $'\t'"$s"$'\t' "$RAW" || continue
    case $s in
      overhead) echo "## Overhead (fixed rate, 60 ms mock, 1 KB, non-streaming)";;
      largeprompt) echo "## Large prompts (64 KB requests, 60 ms mock, 1000 RPS)";;
      anthropic) echo "## Anthropic Messages API (/v1/messages, 60 ms mock, 1 KB, fixed rate)";;
    esac
    echo
    echo "| Host | Gateway | Target RPS | Achieved RPS | Success % | p50 ms | p99 ms | p50 overhead ms | p99 overhead ms | Avg CPU % | Peak CPU % | Peak mem MiB | US\$ per 1M req | Notes |"
    echo "|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"
    awk -F'\t' -v S="$s" 'function note(st,cf,  x){ x=""; if(st=="oom")x="crashed: out of memory"; else if(st ~ /^exited/)x="crashed ("st")"; else if(st=="restarted")x="restarted"; if(cf!="-"&&cf!=""){ x=x (x==""?"":"; ") "config: " cf } return (x==""?"-":x) }
      NR>1 && $5==S && $30=="1" { rows[NR]=$0; if($4=="direct"){b50[$1"|"$7]=$12; b99[$1"|"$7]=$14} }
      END { for(i=2;i<=NR;i++){ if(!(i in rows)) continue; split(rows[i],f,"\t"); if(f[4]=="direct") continue; k=f[1]"|"f[7];
          ok=(f[16]+0>=99.9 && (f[31]=="ok"||f[31]=="-"));
          o50= ok ? sprintf("%+.2f", f[12]-b50[k]) : "n/a"; o99= ok ? sprintf("%+.2f", f[14]-b99[k]) : "n/a";
          cpm= (ok && f[3]!="-" && f[3]!="" && f[10]>0) ? sprintf("%.3f", f[3]/(f[10]*3600)*1e6) : "n/a";
          printf "| %s | %s | %s | %s | %s | %.2f | %.2f | %s | %s | %s | %s | %s | %s | %s |\n", f[1],f[4],f[7],f[10],f[16],f[12],f[14],o50,o99,f[23],f[24],f[26],cpm,note(f[31],f[34]) } }' "$RAW"
    echo
  done
  for rs in realistic realisticanthropic; do
  if grep -q $'\t'"$rs"$'\t' "$RAW"; then
    echo "## Realistic$([[ $rs == realisticanthropic ]] && echo ' on the Anthropic Messages API (/v1/messages)') (streaming, 0.5-5 s responses, 8 KB prompts, 1% injected 429/500)"
    echo
    echo "The mock fails 1% of requests on purpose. Success near 99% means the gateway passed errors through; higher means it retried or failed over."
    echo
    echo "| Host | Gateway | Target RPS | Achieved RPS | Success % | 429s | 5xx | Other errors | First byte p50 ms | First byte p99 ms | Total p50 ms | Total p99 ms | Peak in-flight | Avg CPU % | Peak CPU % | Peak mem MiB | Notes |"
    echo "|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"
    awk -F'\t' -v SC="$rs" 'function note(st,cf,  x){ x=""; if(st=="oom")x="crashed: out of memory"; else if(st ~ /^exited/)x="crashed ("st")"; else if(st=="restarted")x="restarted"; if(cf!="-"&&cf!=""){ x=x (x==""?"":"; ") "config: " cf } return (x==""?"-":x) }
      NR>1 && $5==SC && $30=="1" { printf "| %s | %s | %s | %s | %s | %s | %s | %s | %.1f | %.1f | %.1f | %.1f | %s | %s | %s | %s | %s |\n",
      $1,$4,$7,$10,$16,$19,$20,$21,$17,$18,$12,$14,$22,$23,$24,$26,note($31,$34) }' "$RAW"
    echo
  fi
  done
  if grep -q $'\tlitellm\t' "$RAW"; then
    echo "## Which LiteLLM code path served each scenario"
    echo
    echo "Checked per run with a probe request: an x-litellm-rust: true response header means Rust answered (LiteLLM's Rust front door, LITELLM_RUST_FIRST, >= 1.112.0)."
    echo "No header is not proof of pure Python: from 1.111, /v1/messages to an Anthropic model always makes the model call in LiteLLM's in-process Rust core, which does not set the header on Messages responses. OpenAI-format routes are Python."
    echo
    echo "| Host | Scenario | Load | Path |"
    echo "|---|---|---|---|"
    awk -F'\t' 'NR>1 && $4=="litellm" && $30=="1" { printf "| %s | %s | %s | %s |\n", $1,$5,$7,$29 }' "$RAW"
    echo
  fi
  if awk -F'\t' 'NR>1 && $30+0>1 {f=1} END{exit !f}' "$RAW"; then
    echo "## Repeatability (headline tests run $HEADLINE_REPEATS times)"
    echo
    echo "Tables above show run 1. This shows the spread across all runs: mean, with the lowest and highest in brackets."
    echo
    echo "| Host | Gateway | Scenario | Load | Runs | Throughput req/s | p50 ms | p99 ms | Success % |"
    echo "|---|---|---|---|---|---|---|---|---|"
    awk -F'\t' 'NR>1 { k=$1"|"$4"|"$5"|"$7; n[k]++; order[k]=NR
        for(j=0;j<4;j++){ c=(j==0?10:(j==1?12:(j==2?14:16))); v=$c+0; s[k,j]+=v; if(n[k]==1||v<lo[k,j])lo[k,j]=v; if(n[k]==1||v>hi[k,j])hi[k,j]=v } }
      END { for(k in n) if(n[k]>1){ split(k,f,"|"); printf "%d\t| %s | %s | %s | %s | %d |", order[k],f[1],f[2],f[3],f[4],n[k]
          for(j=0;j<4;j++){ d=(j==0?0:2); printf " %.*f (%.*f-%.*f) |", d,s[k,j]/n[k], d,lo[k,j], d,hi[k,j] } printf "\n" } }' "$RAW" | sort -n | cut -f2-
    echo
  fi
  echo "## Highest clean overhead rate per gateway and host (success >= 99.9%)"
  echo
  echo "| Host | Arch | \$/hr | Gateway | Max clean RPS tested | US\$ per 1M req at that rate |"
  echo "|---|---|---|---|---|---|"
  awk -F'\t' 'NR>1 && $5=="overhead" && $4!="direct" && $30=="1" { k=$1"|"$2"|"$3"|"$4; seen[k]=1; if($16+0>=99.9 && ($31=="ok"||$31=="-") && $7+0>best[k]){best[k]=$7+0; rps[k]=$10} }
    END { for(k in seen){ split(k,f,"|"); b=(k in best)?best[k]:"none"; c=(k in best && f[3]!="-")?sprintf("%.3f", f[3]/(rps[k]*3600)*1e6):"n/a";
          printf "| %s | %s | %s | %s | %s | %s |\n", f[1],f[2],f[3],f[4],b,c } }' "$RAW" | sort
  echo
  echo "## Test hygiene"
  echo
  echo "Checks that each result reflects the gateway alone. 'Host CPU outside the gateway' is the gateway host's CPU minus the gateway container's (averaged over each test's measured window): mostly kernel network processing for the gateway's own traffic, plus the sampler and SSH. A large or growing number would mean background noise. 'Network allowance drops' are EC2 ENA counters (bandwidth, packets per second, connection tracking) on both hosts; non-zero means AWS throttled the network during that test."
  echo
  echo "| Host | Tests | Host CPU outside the gateway, median / max % | Tests with network allowance drops | Crashes or OOM kills |"
  echo "|---|---|---|---|---|"
  awk -F'\t' 'NR>1 && $4!="direct" { n[$1]++; if($32!="-"&&$32!=""){ k=$1; c[k]++; v[k,c[k]]=$32+0 } if($33+0>0) d[$1]++; if($31!="ok"&&$31!="-") x[$1]=x[$1] (x[$1]==""?"":", ") $4" "$5" "$7" r"$30" ("$31")" }
    END { for(h in n){ m=c[h]; for(i=1;i<=m;i++) for(j=i+1;j<=m;j++) if(v[h,j]<v[h,i]){t=v[h,i];v[h,i]=v[h,j];v[h,j]=t}
          med=(m? v[h,int((m+1)/2)] : "-"); mx=(m? v[h,m] : "-"); printf "| %s | %d | %s / %s | %d | %s |\n", h, n[h], med, mx, d[h]+0, (x[h]==""?"none":x[h]) } }' "$RAW" | sort
  echo
  echo "Mock LLM peak CPU across all runs: $(awk -F'\t' 'NR>1 && $28!="-" && $28+0>m {m=$28+0} END{print m+0}' "$RAW")% of $(vcpu_of "$LOADGEN_TYPE")00% available (shows whether the mock was ever the bottleneck)."
  echo
  echo "Cost per 1M requests = instance \$/hr / (achieved RPS x 3600) x 1,000,000 at Sydney on-demand prices."
} >"$OUT"
cat "$OUT"
log "Results: $OUT  (raw: $RAW, environment: $OUTDIR/environment.md)"
