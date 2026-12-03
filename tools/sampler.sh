#!/usr/bin/env bash
# Per-second resource sampler for one container. Runs on the host, as root, in the background.
# Usage: sampler.sh <container-id> <outfile>
# Each line: <epoch s> <container CPU %> <container memory bytes> <whole-host CPU %>
#   CPU %: 100 = one vCPU fully busy. Container memory matches `docker stats` (memory.current - inactive_file).
#   Whole-host CPU lets the report show how much CPU *other* processes used during a test (should be ~0).
# Reads cgroup v2 files directly instead of calling `docker stats` every second, so the sampler itself costs
# almost nothing. It exits on its own when the container's cgroup disappears, so it can never outlive a test.
cid=$1 out=$2
pid=$(docker inspect -f '{{.State.Pid}}' "$cid" 2>/dev/null)
cg=""
if [[ -n "$pid" && "$pid" != 0 ]]; then
  rel=$(awk -F: '$1=="0"{print $3}' "/proc/$pid/cgroup" 2>/dev/null)
  [[ -n "$rel" ]] && cg=/sys/fs/cgroup$rel
fi
[[ -n "${SAMPLER_CG:-}" ]] && cg=$SAMPLER_CG   # for testing the sampler without Docker
[[ -d "$cg" ]] || cg=$(find /sys/fs/cgroup -maxdepth 4 -type d -name "*${cid}*" 2>/dev/null | head -1)
if [[ ! -d "$cg" || ! -f "$cg/cpu.stat" ]]; then echo "0 nocgroup" >"$out"; exit 1; fi
hz=$(getconf CLK_TCK)
read_c() { awk '$1=="usage_usec"{print $2}' "$cg/cpu.stat" 2>/dev/null; }
read_m() { local cur inact; cur=$(cat "$cg/memory.current" 2>/dev/null) || return 1
           inact=$(awk '$1=="inactive_file"{print $2}' "$cg/memory.stat" 2>/dev/null); echo $(( cur - ${inact:-0} )); }
read_h() { awk '$1=="cpu"{print $2+$3+$4+$7+$8}' /proc/stat; }   # user+nice+system+irq+softirq (not idle/iowait/steal)
: >"$out"
pc=$(read_c); ph=$(read_h); pt=$(date +%s%N)
while sleep 1; do
  c=$(read_c) || break; [[ -z "$c" ]] && break
  m=$(read_m) || break
  h=$(read_h); t=$(date +%s%N); dt=$(( t - pt ))
  awk -v ts=$(( t / 1000000000 )) -v c=$c -v pc=$pc -v h=$h -v ph=$ph -v dt=$dt -v hz=$hz -v m=$m \
    'BEGIN{ printf "%d %.1f %d %.1f\n", ts, (c-pc)*1000/dt*100, m, (h-ph)/hz/(dt/1e9)*100 }' >>"$out"
  pc=$c; ph=$h; pt=$t
done
echo "$(date +%s) gone" >>"$out"
