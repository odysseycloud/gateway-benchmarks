#!/usr/bin/env bash
# AWS AgentCore Gateway (managed) vs direct, using the same mock LLM as the main benchmarks.
#
# Creates (all temporary, all deleted at the end):
#   - 1 load-generator EC2 (mock LLM + load generator), default VPC
#   - a CloudFront distribution giving the mock a public HTTPS URL (AgentCore must reach it over HTTPS)
#   - a Cognito user pool + machine client (inbound JWT auth for the gateway)
#   - an IAM role, an API-key credential provider, an AgentCore Gateway and one inference target (-> the mock)
#
# Compares three paths, same load generator, same mock, same region:
#   private     load generator -> mock (same machine; no network)
#   cloudfront  load generator -> CloudFront -> mock (the public HTTPS path, without AgentCore)
#   agentcore   load generator -> AgentCore Gateway -> CloudFront -> mock
#   AgentCore's own cost = agentcore minus cloudfront.
#
# Usage:  AWS_PROFILE=<profile> ./ec2/agentcore-ec2.sh
# Env:    AWS_REGION=ap-southeast-2  LOADGEN_TYPE=c7g.2xlarge  DURATION=60s  WARMUP=10s  KEEP=1
#         AC_OVERHEAD_RATES="50 200 500"  AC_REALISTIC_RATES="20 100 200"  AC_ANTHROPIC_RATE=200
#         SCENARIOS="overhead realistic anthropic"
# Needs:  a recent AWS CLI v2 (with AgentCore inference targets), curl, ssh. About 60-75 min, about US$2-3.
set -euo pipefail
cd "$(dirname "$0")/.."
export AWS_PAGER=""

REGION=${AWS_REGION:-ap-southeast-2}
LOADGEN_TYPE=${LOADGEN_TYPE:-c7g.2xlarge}
DURATION=${DURATION:-60s}
WARMUP=${WARMUP:-10s}
KEEP=${KEEP:-0}
SCENARIOS=${SCENARIOS:-"overhead realistic anthropic"}
AC_OVERHEAD_RATES=${AC_OVERHEAD_RATES:-"50 200 500"}
AC_REALISTIC_RATES=${AC_REALISTIC_RATES:-"20 100 200"}
AC_ANTHROPIC_RATE=${AC_ANTHROPIC_RATE:-200}

TAG=gwbench-ac-$(date +%Y%m%d-%H%M%S)
OUTDIR=results/agentcore-${TAG#gwbench-ac-}
mkdir -p "$OUTDIR/histograms"
KEY="$OUTDIR/key.pem"
WORK=$(mktemp -d)

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
awsr() { aws --region "$REGION" "$@"; }
acc() { aws --region "$REGION" bedrock-agentcore-control "$@"; }

# ---------- preflight ----------
command -v aws >/dev/null || { echo "aws CLI not found"; exit 1; }
if ! aws bedrock-agentcore-control create-gateway-target help 2>/dev/null | grep -qi "inference"; then
  echo "!! Your AWS CLI doesn't know AgentCore inference targets yet. Update it (e.g. 'brew upgrade awscli') and retry."
  exit 1
fi
ACCOUNT=$(awsr sts get-caller-identity --query Account --output text)
log "AWS identity: $(awsr sts get-caller-identity --query Arn --output text)"
log "Run name: $TAG   (results in $OUTDIR)"
MYIP=$(curl -fsS https://checkip.amazonaws.com | tr -d '[:space:]')
log "AgentCore Gateway quotas in $REGION (informational):"
awsr service-quotas list-service-quotas --service-code bedrock-agentcore \
  --query "Quotas[?contains(QuotaName, 'ateway')].[QuotaName,Value]" --output text 2>/dev/null | sed 's/^/   /' || echo "   (could not read quotas)"

# ---------- state for cleanup ----------
INSTANCE_ID="" SG_ID="" KEY_CREATED=0 CF_ID="" POOL_ID="" POOL_DOMAIN="" ROLE_NAME="" CRED_NAME="" GW_ID="" TARGET_ID="" CLEANED=0
cleanup() {
  local rc=$?
  [[ "$CLEANED" == "1" ]] && exit $rc
  CLEANED=1
  trap - EXIT INT TERM
  if [[ "$KEEP" == "1" ]]; then
    log "KEEP=1: leaving resources for $TAG in place. Delete them yourself (see the list in $OUTDIR/resources.txt)."
    exit $rc
  fi
  log "Cleaning up $TAG"
  if [[ -n "$CF_ID" ]]; then
    log "  disabling CloudFront $CF_ID (deletion finishes at the end; this takes a few minutes)"
    awsr cloudfront get-distribution-config --id "$CF_ID" --query DistributionConfig >"$WORK/cf.json" 2>/dev/null || true
    etag=$(awsr cloudfront get-distribution-config --id "$CF_ID" --query ETag --output text 2>/dev/null || true)
    if [[ -s "$WORK/cf.json" && -n "$etag" ]]; then
      sed -e 's/"Enabled": true/"Enabled": false/' "$WORK/cf.json" >"$WORK/cf-off.json"
      awsr cloudfront update-distribution --id "$CF_ID" --if-match "$etag" --distribution-config "file://$WORK/cf-off.json" >/dev/null 2>&1 || true
    fi
  fi
  if [[ -n "$TARGET_ID" ]]; then acc delete-gateway-target --gateway-identifier "$GW_ID" --target-id "$TARGET_ID" >/dev/null 2>&1 || true; sleep 15; fi
  if [[ -n "$GW_ID" ]]; then
    for i in $(seq 1 12); do acc delete-gateway --gateway-identifier "$GW_ID" >/dev/null 2>&1 && break; sleep 10; done
  fi
  [[ -n "$CRED_NAME" ]] && { acc delete-api-key-credential-provider --name "$CRED_NAME" >/dev/null 2>&1 || true; }
  if [[ -n "$ROLE_NAME" ]]; then
    aws iam delete-role-policy --role-name "$ROLE_NAME" --policy-name outbound >/dev/null 2>&1 || true
    aws iam delete-role --role-name "$ROLE_NAME" >/dev/null 2>&1 || true
  fi
  if [[ -n "$POOL_ID" ]]; then
    [[ -n "$POOL_DOMAIN" ]] && { awsr cognito-idp delete-user-pool-domain --domain "$POOL_DOMAIN" --user-pool-id "$POOL_ID" >/dev/null 2>&1 || true; }
    awsr cognito-idp delete-user-pool --user-pool-id "$POOL_ID" >/dev/null 2>&1 || true
  fi
  if [[ -n "$INSTANCE_ID" ]]; then
    awsr ec2 terminate-instances --instance-ids "$INSTANCE_ID" >/dev/null 2>&1 || true
    awsr ec2 wait instance-terminated --instance-ids "$INSTANCE_ID" 2>/dev/null || true
  fi
  [[ -n "$SG_ID" ]] && { awsr ec2 delete-security-group --group-id "$SG_ID" >/dev/null 2>&1 || true; }
  [[ "$KEY_CREATED" == "1" ]] && { awsr ec2 delete-key-pair --key-name "$TAG" >/dev/null 2>&1 || true; }
  if [[ -n "$CF_ID" ]]; then
    log "  waiting for CloudFront to finish disabling, then deleting it"
    if awsr cloudfront wait distribution-deployed --id "$CF_ID" 2>/dev/null; then
      etag=$(awsr cloudfront get-distribution --id "$CF_ID" --query ETag --output text 2>/dev/null || true)
      awsr cloudfront delete-distribution --id "$CF_ID" --if-match "$etag" >/dev/null 2>&1 \
        && log "  CloudFront deleted" \
        || echo "  !! Could not delete CloudFront $CF_ID yet. It is disabled (no cost). Delete it later in the console."
    else
      echo "  !! CloudFront $CF_ID still updating. It is disabled (no cost). Delete it later in the console."
    fi
  fi
  rm -rf "$WORK"
  log "Cleanup done"
  exit $rc
}
trap cleanup EXIT
trap 'echo; echo "Interrupted"; exit 130' INT TERM
note() { echo "$*" >>"$OUTDIR/resources.txt"; }

# ---------- network + load generator ----------
VPC=$(awsr ec2 describe-vpcs --filters Name=isDefault,Values=true --query 'Vpcs[0].VpcId' --output text)
SUBNET=$(awsr ec2 describe-subnets --filters Name=vpc-id,Values="$VPC" Name=default-for-az,Values=true --query 'Subnets[0].SubnetId' --output text)
SG_ID=$(awsr ec2 create-security-group --group-name "$TAG" --description "agentcore benchmark (temporary)" --vpc-id "$VPC" --query GroupId --output text); note "security group $SG_ID"
awsr ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 22 --cidr "$MYIP/32" >/dev/null
CF_PL=$(awsr ec2 describe-managed-prefix-lists --filters Name=prefix-list-name,Values=com.amazonaws.global.cloudfront.origin-facing --query 'PrefixLists[0].PrefixListId' --output text)
awsr ec2 authorize-security-group-ingress --group-id "$SG_ID" --ip-permissions "IpProtocol=tcp,FromPort=8000,ToPort=8000,PrefixListIds=[{PrefixListId=$CF_PL}]" >/dev/null
awsr ec2 create-key-pair --key-name "$TAG" --query KeyMaterial --output text >"$KEY"; KEY_CREATED=1; chmod 600 "$KEY"; note "key pair $TAG"

cat >"$WORK/ud.sh" <<'EOF'
#!/bin/bash
set -e
dnf install -y docker jq
systemctl enable --now docker
mkdir -p /usr/local/lib/docker/cli-plugins
curl -fsSL "https://github.com/docker/compose/releases/latest/download/docker-compose-linux-$(uname -m)" -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose
printf 'net.ipv4.ip_local_port_range = 1024 65000\nnet.core.somaxconn = 65535\nnet.ipv4.tcp_tw_reuse = 1\n' >/etc/sysctl.d/99-gwbench.conf
sysctl --system >/dev/null
touch /var/tmp/gwbench-ready
EOF
ARCH=$(awsr ec2 describe-instance-types --instance-types "$LOADGEN_TYPE" --query 'InstanceTypes[0].ProcessorInfo.SupportedArchitectures[0]' --output text)
VCPU=$(awsr ec2 describe-instance-types --instance-types "$LOADGEN_TYPE" --query 'InstanceTypes[0].VCpuInfo.DefaultVCpus' --output text)
AMI=$(awsr ssm get-parameter --name "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-$ARCH" --query Parameter.Value --output text)
log "Launching load generator ($LOADGEN_TYPE)"
INSTANCE_ID=$(awsr ec2 run-instances --instance-type "$LOADGEN_TYPE" --image-id "$AMI" --key-name "$TAG" \
  --security-group-ids "$SG_ID" --subnet-id "$SUBNET" --user-data "file://$WORK/ud.sh" \
  --block-device-mappings '[{"DeviceName":"/dev/xvda","Ebs":{"VolumeSize":30,"VolumeType":"gp3"}}]' \
  --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=$TAG-loadgen},{Key=Purpose,Value=gateway-benchmarks},{Key=Run,Value=$TAG}]" \
  --query 'Instances[0].InstanceId' --output text); note "instance $INSTANCE_ID"
awsr ec2 wait instance-running --instance-ids "$INSTANCE_ID"
LIP=$(awsr ec2 describe-instances --instance-ids "$INSTANCE_ID" --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)
LDNS=$(awsr ec2 describe-instances --instance-ids "$INSTANCE_ID" --query 'Reservations[0].Instances[0].PublicDnsName' --output text)

SSH_OPTS=(-i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=10 -o ServerAliveInterval=15)
rsh() { ssh "${SSH_OPTS[@]}" "ec2-user@$LIP" "$@"; }

# ---------- CloudFront in front of the mock (start early: it takes several minutes) ----------
log "Creating CloudFront distribution for the mock (public HTTPS)"
cat >"$WORK/cf-create.json" <<EOF
{
  "CallerReference": "$TAG",
  "Comment": "gateway benchmark mock (temporary) $TAG",
  "Enabled": true,
  "PriceClass": "PriceClass_All",
  "HttpVersion": "http2",
  "Origins": {"Quantity": 1, "Items": [{
    "Id": "mock", "DomainName": "$LDNS",
    "CustomOriginConfig": {"HTTPPort": 8000, "HTTPSPort": 443, "OriginProtocolPolicy": "http-only",
      "OriginReadTimeout": 60, "OriginKeepaliveTimeout": 60,
      "OriginSslProtocols": {"Quantity": 1, "Items": ["TLSv1.2"]}}}]},
  "DefaultCacheBehavior": {
    "TargetOriginId": "mock", "ViewerProtocolPolicy": "https-only", "Compress": false,
    "AllowedMethods": {"Quantity": 7, "Items": ["GET","HEAD","OPTIONS","PUT","POST","PATCH","DELETE"],
      "CachedMethods": {"Quantity": 2, "Items": ["GET","HEAD"]}},
    "CachePolicyId": "4135ea2d-6df8-44a3-9df3-4b5a84be39ad",
    "OriginRequestPolicyId": "b689b0a8-53d0-40ab-baf2-68738e2966ac"
  }
}
EOF
read -r CF_ID CF_DOMAIN <<<"$(awsr cloudfront create-distribution --distribution-config "file://$WORK/cf-create.json" \
  --query 'Distribution.[Id,DomainName]' --output text)"
note "cloudfront $CF_ID ($CF_DOMAIN)"
log "  CloudFront $CF_ID -> https://$CF_DOMAIN"

# ---------- Cognito (inbound JWT for the gateway) ----------
log "Creating Cognito user pool and machine client"
POOL_ID=$(awsr cognito-idp create-user-pool --pool-name "$TAG" --query UserPool.Id --output text); note "cognito pool $POOL_ID"
POOL_DOMAIN=$TAG
awsr cognito-idp create-user-pool-domain --domain "$POOL_DOMAIN" --user-pool-id "$POOL_ID" >/dev/null
awsr cognito-idp create-resource-server --user-pool-id "$POOL_ID" --identifier gwbench --name gwbench \
  --scopes ScopeName=invoke,ScopeDescription=invoke >/dev/null
read -r CLIENT_ID CLIENT_SECRET <<<"$(awsr cognito-idp create-user-pool-client --user-pool-id "$POOL_ID" --client-name "$TAG" \
  --generate-secret --allowed-o-auth-flows client_credentials --allowed-o-auth-scopes gwbench/invoke \
  --allowed-o-auth-flows-user-pool-client --access-token-validity 12 --token-validity-units AccessToken=hours \
  --query 'UserPoolClient.[ClientId,ClientSecret]' --output text)"
DISCOVERY="https://cognito-idp.$REGION.amazonaws.com/$POOL_ID/.well-known/openid-configuration"
TOKEN_URL="https://$POOL_DOMAIN.auth.$REGION.amazoncognito.com/oauth2/token"

# ---------- IAM role + outbound credential ----------
log "Creating IAM role and API-key credential provider for the gateway"
ROLE_NAME="$TAG-agentcore"; note "iam role $ROLE_NAME"
cat >"$WORK/trust.json" <<EOF
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"bedrock-agentcore.amazonaws.com"},"Action":"sts:AssumeRole",
 "Condition":{"StringEquals":{"aws:SourceAccount":"$ACCOUNT"},"ArnLike":{"aws:SourceArn":"arn:aws:bedrock-agentcore:$REGION:$ACCOUNT:*"}}}]}
EOF
cat >"$WORK/perm.json" <<'EOF'
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":["bedrock-agentcore:GetResourceApiKey","bedrock-agentcore:GetApiKeyCredential",
 "bedrock-agentcore:GetWorkloadAccessToken","bedrock-agentcore:GetWorkloadAccessTokenForJWT","secretsmanager:GetSecretValue"],"Resource":"*"}]}
EOF
ROLE_ARN=$(aws iam create-role --role-name "$ROLE_NAME" --assume-role-policy-document "file://$WORK/trust.json" --query Role.Arn --output text)
aws iam put-role-policy --role-name "$ROLE_NAME" --policy-name outbound --policy-document "file://$WORK/perm.json"
CRED_NAME="$TAG-key"; note "api key credential provider $CRED_NAME"
CRED_ARN=$(acc create-api-key-credential-provider --name "$CRED_NAME" --api-key mock-upstream-key --query credentialProviderArn --output text)
sleep 15   # IAM propagation

# ---------- gateway + inference target ----------
log "Creating AgentCore Gateway"
read -r GW_ID GW_URL <<<"$(acc create-gateway --name "$TAG" --role-arn "$ROLE_ARN" --protocol-type MCP --authorizer-type CUSTOM_JWT \
  --authorizer-configuration "{\"customJWTAuthorizer\":{\"allowedClients\":[\"$CLIENT_ID\"],\"discoveryUrl\":\"$DISCOVERY\"}}" \
  --query '[gatewayId,gatewayUrl]' --output text)"
note "agentcore gateway $GW_ID"
for i in $(seq 1 60); do
  st=$(acc get-gateway --gateway-identifier "$GW_ID" --query status --output text)
  [[ "$st" == "READY" ]] && break
  [[ "$st" == *FAIL* ]] && { echo "!! gateway $st: $(acc get-gateway --gateway-identifier "$GW_ID" --query statusReasons --output text)"; exit 1; }
  sleep 10
done
GW_HOST=$(echo "$GW_URL" | sed -E 's#^https://([^/]+).*#\1#')
log "  gateway $GW_ID ready at https://$GW_HOST"

log "Waiting for CloudFront to deploy (usually 5-10 minutes)"
rsh 'for i in $(seq 1 90); do test -f /var/tmp/gwbench-ready && exit 0; sleep 5; done; exit 1'
COPYFILE_DISABLE=1 tar czf - --no-xattrs --exclude results --exclude 'bifrost/data/*.db*' --exclude 'bifrost/data/logs' --exclude ec2 . \
  | rsh 'rm -rf kit && mkdir kit && tar xzf - -C kit --warning=no-unknown-keyword && chmod -R a+rX kit'
rsh "cd kit && sudo DOCKER_BUILDKIT=0 docker build -q -t gwbench-tools:local . >/dev/null"
PLAT=linux/$([[ "$ARCH" == "arm64" ]] && echo arm64 || echo amd64)
mock_up() { # env...
  rsh "cd kit && sudo env PLATFORM=$PLAT MOCK_CPUS=$VCPU $* docker compose up -d --no-build --force-recreate mock" >/dev/null 2>&1
  rsh 'for k in $(seq 1 30); do curl -fs localhost:8000/healthz >/dev/null && exit 0; sleep 1; done; exit 1'
}
mock_up LATENCY_MS=60 RESP_BYTES=1024
awsr cloudfront wait distribution-deployed --id "$CF_ID"
for i in $(seq 1 30); do curl -fs "https://$CF_DOMAIN/healthz" >/dev/null && break; sleep 5; done
curl -fs "https://$CF_DOMAIN/healthz" >/dev/null || { echo "!! mock not reachable through CloudFront"; exit 1; }
log "  mock reachable at https://$CF_DOMAIN"

log "Creating inference target (AgentCore -> CloudFront -> mock)"
cat >"$WORK/target.json" <<EOF
{"inference":{"provider":{"endpoint":"https://$CF_DOMAIN","operations":[
  {"path":"/v1/chat/completions","models":[{"model":"gpt-4o-mini"}]},
  {"path":"/v1/messages","models":[{"model":"claude-mock"}]}]}}}
EOF
cat >"$WORK/cred.json" <<EOF
[{"credentialProviderType":"API_KEY","credentialProvider":{"apiKeyCredentialProvider":{"providerArn":"$CRED_ARN",
  "credentialLocation":"HEADER","credentialParameterName":"Authorization","credentialPrefix":"Bearer "}}}]
EOF
TARGET_ID=$(acc create-gateway-target --gateway-identifier "$GW_ID" --name mock \
  --target-configuration "file://$WORK/target.json" --credential-provider-configurations "file://$WORK/cred.json" \
  --query targetId --output text)
for i in $(seq 1 30); do
  st=$(acc get-gateway-target --gateway-identifier "$GW_ID" --target-id "$TARGET_ID" --query status --output text)
  [[ "$st" == "READY" ]] && break
  [[ "$st" == *FAIL* ]] && { echo "!! target $st: $(acc get-gateway-target --gateway-identifier "$GW_ID" --target-id "$TARGET_ID" --query statusReasons --output text)"; exit 1; }
  sleep 10
done
log "  inference target ready"

# ---------- token + smoke test ----------
TOKEN=""
for i in $(seq 1 30); do
  TOKEN=$(curl -s -u "$CLIENT_ID:$CLIENT_SECRET" -d "grant_type=client_credentials&scope=gwbench/invoke" "$TOKEN_URL" \
    | sed -n 's/.*"access_token":"\([^"]*\)".*/\1/p')
  [[ -n "$TOKEN" ]] && break; sleep 10
done
[[ -z "$TOKEN" ]] && { echo "!! could not get a Cognito token"; exit 1; }
AC_BASE="https://$GW_HOST/inference"
log "Smoke test through AgentCore"
code=$(curl -s -o "$WORK/smoke.txt" -w '%{http_code}' -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"model":"gpt-4o-mini","messages":[{"role":"user","content":"hi"}]}' "$AC_BASE/v1/chat/completions")
echo "   HTTP $code: $(head -c 300 "$WORK/smoke.txt")"
[[ "$code" != "200" ]] && { echo "!! AgentCore smoke test failed. Check the response above."; exit 1; }

# ---------- tests ----------
RAW="$OUTDIR/raw.tsv"
printf 'path\tscenario\tload\trequests\terrors\trps\tmean\tp50\tp90\tp99\tmax\tsuccess\tttfb_p50\tttfb_p99\terr_429\terr_5xx\terr_other\tpeak_inflight\n' >"$RAW"
url_for() { # path api
  local p=/v1/chat/completions; [[ "$2" == "anthropic" ]] && p=/v1/messages
  case $1 in private) echo "http://localhost:8000$p";; cloudfront) echo "https://$CF_DOMAIN$p";; agentcore) echo "$AC_BASE$p";; esac
}
for s in $SCENARIOS; do
  case $s in
    overhead)  menv="LATENCY_MS=60 RESP_BYTES=1024"; rates=$AC_OVERHEAD_RATES; api=openai; model=gpt-4o-mini; extra="-payload 1024";;
    realistic) menv="LATENCY_MIN_MS=500 LATENCY_MAX_MS=5000 TTFT_FRACTION=0.2 STREAM_CHUNKS=50 RESP_BYTES=2048 ERROR_RATE=0.01"
               rates=$AC_REALISTIC_RATES; api=openai; model=gpt-4o-mini; extra="-payload 8192 -stream";;
    anthropic) menv="LATENCY_MS=60 RESP_BYTES=1024"; rates=$AC_ANTHROPIC_RATE; api=anthropic; model=claude-mock; extra="-payload 1024";;
    *) continue;;
  esac
  log "Scenario $s (mock: $menv)"
  mock_up $menv
  for path in private cloudfront agentcore; do
    for L in $rates; do
      rid="$path-$s-$L"
      echo "   $path $s @ $L req/s for $DURATION ..."
      line=$(rsh "mkdir -p /tmp/h && chmod 777 /tmp/h && rm -f /tmp/h/out.json && sudo docker run --rm --network host --ulimit nofile=1048576:1048576 -v /tmp/h:/h --entrypoint bench gwbench-tools:local \
        -name '$path' -url '$(url_for "$path" "$api")' -model '$model' -api $api -key '$TOKEN' -rate $L -d $DURATION -warmup $WARMUP $extra -hist-out /h/out.json" \
        2>>"$OUTDIR/bench-errors.txt" | tail -1) || line=""
      rsh "cat /tmp/h/out.json" >"$OUTDIR/histograms/$rid.json" 2>/dev/null || true
      [[ -z "$line" ]] && { echo "   !! no result for $rid"; continue; }
      read -r n l req err rps mean p50 p90 p99 max succ tf50 tf99 e4 e5 eo pk <<<"$line"
      printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
        "$path" "$s" "$L" "$req" "$err" "$rps" "$mean" "$p50" "$p90" "$p99" "$max" "$succ" "$tf50" "$tf99" "$e4" "$e5" "$eo" "$pk" >>"$RAW"
      printf '      rps=%s p50=%.2fms p99=%.2fms success=%s%% 429s=%s 5xx=%s\n' "$rps" "$p50" "$p99" "$succ" "$e4" "$e5"
    done
  done
done

# ---------- report ----------
OUT="$OUTDIR/results.md"
{
  echo "# AWS AgentCore Gateway vs direct ($REGION) ${TAG#gwbench-ac-}"
  echo
  echo "Same load generator ($LOADGEN_TYPE) and mock LLM for every path. ${DURATION} measured after ${WARMUP} warm-up, fixed request rate."
  echo
  echo "- **private**: load generator to mock, same machine (no network)"
  echo "- **cloudfront**: load generator to CloudFront to mock (the public HTTPS path AgentCore also uses)"
  echo "- **agentcore**: load generator to AgentCore Gateway (JWT auth) to CloudFront to mock"
  echo
  echo "AgentCore's own added latency = agentcore minus cloudfront at the same load. CPU and memory are not visible for a managed service."
  echo
  echo "| Scenario | Path | Target RPS | Achieved RPS | Success % | 429s | 5xx | p50 ms | p99 ms | First byte p50 ms | Added p50 ms | Added p99 ms |"
  echo "|---|---|---|---|---|---|---|---|---|---|---|---|"
  awk -F'\t' 'NR>1 { k=$2"|"$3; rows[NR]=$0; if($1=="private"){pv50[k]=$8; pv99[k]=$10} if($1=="cloudfront"){cf50[k]=$8; cf99[k]=$10} }
    END { for(i=2;i<=NR;i++){ split(rows[i],f,"\t"); k=f[2]"|"f[3];
        if(f[1]=="private"){a="baseline"; b="baseline"}
        else if(f[1]=="cloudfront"){a=sprintf("%+.2f vs private", f[8]-pv50[k]); b=sprintf("%+.2f vs private", f[10]-pv99[k])}
        else {a=sprintf("**%+.2f vs cloudfront**", f[8]-cf50[k]); b=sprintf("**%+.2f vs cloudfront**", f[10]-cf99[k])}
        printf "| %s | %s | %s | %s | %s | %s | %s | %.2f | %.2f | %.2f | %s | %s |\n", f[2],f[1],f[3],f[6],f[12],f[15],f[16],f[8],f[10],f[13],a,b } }' "$RAW"
  echo
  echo "Realistic scenario: the mock fails 1% of requests on purpose (429/500); success near 99% means errors were passed through."
  echo
  echo "AgentCore Gateway pricing at the time of writing: about US\$0.005 per 1,000 invocations (check the AgentCore pricing page)."
} >"$OUT"
cat "$OUT"
log "Results: $OUT  (raw: $RAW, histograms: $OUTDIR/histograms)"
