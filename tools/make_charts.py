#!/usr/bin/env python3
"""Charts and a numbers summary from one EC2 benchmark run.

Usage: python3 tools/make_charts.py results/ec2-<ts> [--host c8g.xlarge]

Writes <run>/charts/*.png, chart-data.csv (every number plotted) and summary.md (headline numbers + cost model).
Rules: a result only counts as "clean" if the gateway did not crash, success >= 99.9 % and p99 is within 100 ms of
direct (streaming test: success within 0.5 points of direct, since the mock fails 1% on purpose). Where a test was
repeated, charts use the mean of the repeats. Failed or crashed tests are labelled as such, never plotted as values.
"""
import csv, json, math, os, sys, textwrap, statistics as st
from collections import defaultdict
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

GW = ["agentgateway", "bifrost", "agentrouter", "litellm"]
LABEL = {"agentgateway": "agentgateway", "bifrost": "Bifrost", "agentrouter": "Agent Router", "litellm": "LiteLLM (Python path)", "direct": "Direct (no gateway)"}
COLOR = {"agentgateway": "#257de0", "bifrost": "#f47230", "agentrouter": "#8e5bd0", "litellm": "#00b894", "direct": "#8a8f98"}
INK, MUTED, GRID = "#1f2328", "#5b616b", "#e6e8eb"
HOSTLABEL = {"c7g.xlarge": "Graviton3\nc7g.xlarge", "c8g.xlarge": "Graviton4\nc8g.xlarge", "c7i.xlarge": "Intel SPR\nc7i.xlarge"}
# Pod resource prices derived from c8g.xlarge Sydney on-demand (US$0.2076/hr = 4 vCPU x 0.041 + 8 GB x 0.0055)
VCPU_HR, GB_HR, HOURS = 0.041, 0.0055, 8760
HEADROOM, ZONES, REPLICA_VCPU = 1.3, 3, 4
MIN_REPLICAS = ZONES   # one replica per availability zone
ZONE_FACTOR = ZONES / (ZONES - 1)   # lose one zone, the others still carry all the traffic
TRAFFIC = [500, 2000, 5000, 20000]
MAX_ADDED_P99_MS = 100   # a fixed-rate test only counts as clean if p99 is within 100 ms of direct

run = sys.argv[1].rstrip("/")
host = sys.argv[sys.argv.index("--host") + 1] if "--host" in sys.argv else "c8g.xlarge"
out = os.path.join(run, "charts"); os.makedirs(out, exist_ok=True)

rows = list(csv.DictReader(open(os.path.join(run, "raw.tsv")), delimiter="\t"))
def f(x):
    try: return float(x)
    except (TypeError, ValueError): return None
for r in rows:
    r.setdefault("gw_state", "ok" if r["gateway"] != "direct" else "-")
    r["clean"] = (f(r["success"]) or 0) >= 99.9 and r.get("gw_state", "ok") in ("ok", "-", None, "")

groups = defaultdict(list)  # (host, gw, scenario, load) -> rows (repeats)
for r in rows: groups[(r["host"], r["gateway"], r["scenario"], r["load"])].append(r)
def agg(h, g, s, l, col):
    rs = groups.get((h, g, s, str(l)), [])
    v = [f(r[col]) for r in rs if f(r[col]) is not None]
    return st.mean(v) if v else None
def rng(h, g, s, l, col, minus=0.0):
    """(low, high) across repeats, or None when there is only one run."""
    rs = groups.get((h, g, s, str(l)), [])
    v = [f(r[col]) - minus for r in rs if f(r[col]) is not None]
    return (max(0.0, min(v)), max(v)) if len(v) > 1 else None
def ok_row(r):
    """Clean = no crash and success >= 99.9 %. In the realistic scenario the mock fails 1% on purpose, so there
    clean = success within 0.5 points of the direct-to-mock baseline at the same rate on the same host."""
    if r.get("gw_state", "ok") not in ("ok", "-", None, ""): return False
    if r["scenario"] == "realistic":
        base = agg(r["host"], "direct", "realistic", r["load"], "success")
        return base is not None and (f(r["success"]) or 0) >= base - 0.5
    if (f(r["success"]) or 0) < 99.9: return False
    if r["scenario"] == "lin": return True   # closed-loop max-throughput test: latency rises by design
    base99 = agg(r["host"], "direct", r["scenario"], r["load"], "p99")
    # served every request, but so slowly it would time out in practice -> not clean
    return base99 is None or (f(r["p99"]) or 0) - base99 <= MAX_ADDED_P99_MS
def clean(h, g, s, l):
    rs = groups.get((h, g, s, str(l)), [])
    return bool(rs) and all(ok_row(r) for r in rs)
def status(h, g, s, l):
    rs = groups.get((h, g, s, str(l)), [])
    if not rs: return "not run"
    bad = [r for r in rs if not ok_row(r)]
    if not bad: return "ok"
    st_ = {r.get("gw_state") for r in bad}
    if "oom" in st_: return "crashed (out of memory)"
    if all((f(r["success"]) or 0) >= 99.9 for r in bad): return "too slow (p99 {:.1f} s)".format(max((f(r["p99"]) or 0) for r in bad) / 1000)
    if any(x and x.startswith("exited") for x in st_): return "crashed"
    return "failed ({:.0f}% success)".format(min(f(r["success"]) or 0 for r in bad))
hosts = sorted({r["host"] for r in rows}, key=lambda h: ["c7g.xlarge", "c8g.xlarge", "c7i.xlarge"].index(h) if h in HOSTLABEL else 9)
data = []  # chart-data.csv rows
def rec(chart, **kw): data.append(dict(chart=chart, **kw))

plt.rcParams.update({"font.size": 10, "axes.edgecolor": GRID, "axes.labelcolor": MUTED, "xtick.color": MUTED,
                     "ytick.color": MUTED, "axes.titlesize": 13, "axes.titleweight": "bold", "axes.titlecolor": INK,
                     "axes.spines.top": False, "axes.spines.right": False, "axes.grid": True, "grid.color": GRID,
                     "grid.linewidth": 0.8, "axes.axisbelow": True, "text.parse_math": False})
BETTER = {"1": "higher", "2": "lower", "3": "lower", "4": "higher", "5": "lower", "6": "lower",
          "7": "lower", "8": "lower", "9": "lower"}   # chart 10 says it per panel
def finish(fig, name, title, sub, note=None):
    fig.suptitle(title, x=0.01, ha="left", fontsize=14, fontweight="bold", color=INK, y=0.995)
    b = BETTER.get(name.split("-")[0])
    if b:
        fig.text(0.99, 0.985, ("\u2191 Higher" if b == "higher" else "\u2193 Lower") + " is better", ha="right", va="top",
                 fontsize=10, fontweight="bold", color="white",
                 bbox=dict(boxstyle="round,pad=0.35", fc="#1E7B4F", ec="none"))
    width = int(fig.get_figwidth() * 14)
    sub = "\n".join(textwrap.wrap(sub, width))
    fig.text(0.01, 0.935, sub, ha="left", va="top", fontsize=9.5, color=MUTED)
    if note: note = "\n".join(textwrap.wrap(note, int(fig.get_figwidth() * 17)))
    if note: fig.text(0.01, 0.01, note, ha="left", va="bottom", fontsize=8, color=MUTED)
    nl = sub.count("\n")
    fig.tight_layout(rect=(0, (0.05 + 0.03 * note.count("\n")) if note else 0, 1, 0.88 - 0.05 * nl))
    fig.savefig(os.path.join(out, name), dpi=200, facecolor="white"); plt.close(fig)
def bars(ax, names, vals, fmt, notes=None, horizontal=True, errs=None):
    pos = range(len(names))
    for i, (g, v) in enumerate(zip(names, vals)):
        if v is None:
            (ax.text(0, i, "  " + (notes or {}).get(g, "n/a"), va="center", ha="left", color=MUTED, fontsize=9)
             if horizontal else ax.text(i, 0, (notes or {}).get(g, "n/a"), ha="center", va="bottom", color=MUTED, fontsize=8, rotation=90))
            continue
        if horizontal:
            ax.barh(i, v, color=COLOR[g], height=0.62, edgecolor="white", linewidth=2)
            e = (errs or {}).get(g)
            if e: ax.errorbar(v, i, xerr=[[v - e[0]], [e[1] - v]], fmt="none", ecolor=INK, elinewidth=1, capsize=4)
            ax.text(max(v, e[1] if e else v), i, "  " + fmt(v), va="center", ha="left", color=INK, fontsize=9)
        else:
            ax.bar(i, v, color=COLOR[g], width=0.62, edgecolor="white", linewidth=2)
            ax.text(i, v, fmt(v), ha="center", va="bottom", color=INK, fontsize=9)
    if horizontal:
        ax.set_yticks(list(pos)); ax.set_yticklabels([LABEL[g] for g in names]); ax.set_ylim(len(names) - 0.35, -0.6); ax.grid(axis="y", visible=False)
    else:
        ax.set_xticks(list(pos)); ax.set_xticklabels([LABEL[g] for g in names]); ax.grid(axis="x", visible=False)

gws = [g for g in GW if any(r["gateway"] == g for r in rows)]
H = HOSTLABEL.get(host, host).replace("\n", " ")
summary = []

# 1. Lin method: max throughput
if any(r["scenario"] == "lin" for r in rows):
    vals = [agg(host, g, "lin", "max", "rps") for g in gws]
    d = agg(host, "direct", "lin", "max", "rps")
    for g, v in zip(gws, vals): rec("1-max-throughput", host=host, gateway=g, value=v, unit="req/s")
    fig, ax = plt.subplots(figsize=(10, 4.2))
    errs = {g: rng(host, g, "lin", "max", "rps") for g in gws}
    bars(ax, gws, vals, lambda v: f"{v:,.0f} req/s", errs=errs)
    ax.set_xlabel("requests per second (higher is better)"); ax.set_xlim(0, max(v for v in vals if v) * 1.22)
    finish(fig, "1-max-throughput.png", "Maximum throughput through one gateway",
           f"Lin Sun's method: fortio, 32 connections, instant mock LLM, 1 KB request and response. {H}, 4 vCPU. Mean of repeats.",
           (f"Direct to the mock, no gateway: {d:,.0f} req/s. " if d else "") + ("Whiskers show the lowest and highest of the repeated runs." if any(errs.values()) else "") or None)
    summary.append(("Max throughput, " + H, {LABEL[g]: (f"{v:,.0f} req/s" if v else "n/a") for g, v in zip(gws, vals)}))

# 2. Lin method: latency at 3000 QPS
if any(r["scenario"] == "lin" and r["load"] == "3000" for r in rows):
    fig, ax = plt.subplots(figsize=(10, 4.6))
    pct = [("p50", "p50"), ("p90", "p90"), ("p99", "p99")]
    ok = [g for g in gws if (agg(host, g, "lin", "3000", "rps") or 0) >= 2900]
    skipped = [g for g in gws if g not in ok]
    w = 0.8 / max(1, len(ok) + 1)
    series = ["direct"] + ok
    for j, g in enumerate(series):
        for i, (lab, col) in enumerate(pct):
            v = agg(host, g, "lin", "3000", col)
            if v is None: continue
            x = i + (j - (len(series) - 1) / 2) * w
            ax.bar(x, v, width=w * 0.9, color=COLOR[g], edgecolor="white", linewidth=2, label=LABEL[g] if i == 0 else None)
            ax.text(x, v, f"{v:.1f}", ha="center", va="bottom", fontsize=8, color=INK)
            rec("2-latency-3000qps", host=host, gateway=g, percentile=lab, value=v, unit="ms")
    ax.set_xticks(range(len(pct))); ax.set_xticklabels([p[0] for p in pct]); ax.set_ylabel("latency, ms (lower is better)")
    ax.grid(axis="x", visible=False); ax.legend(frameon=False, ncol=len(series), loc="upper left")
    note = ("Not shown, could not sustain 3,000 req/s: " + ", ".join(f"{LABEL[g]} ({agg(host, g, 'lin', '3000', 'rps') or 0:,.0f} req/s)" for g in skipped)) if skipped else None
    finish(fig, "2-latency-3000qps.png", "Latency at a steady 3,000 requests per second",
           f"Lin Sun's method: fortio, 32 connections, 30 s, instant mock LLM, 1 KB. {H}. Mean of repeats.", note)

# 3. Added p99 latency per rate (small multiples)
rates = sorted({int(r["load"]) for r in rows if r["scenario"] == "overhead"})
if rates:
    fig, axes = plt.subplots(1, len(rates), figsize=(4 * len(rates), 3.9), sharey=True)
    axes = axes if len(rates) > 1 else [axes]; tops = []; any_err = False
    for ax, L in zip(axes, rates):
        base = agg(host, "direct", "overhead", L, "p99")
        vals, notes = [], {}
        for g in gws:
            if clean(host, g, "overhead", L) and base is not None:
                v = max(0.0, agg(host, g, "overhead", L, "p99") - base)
            else:
                v = None; notes[g] = status(host, g, "overhead", L)
            vals.append(v); rec("3-added-p99", host=host, gateway=g, rate=L, value=v, unit="ms", status=status(host, g, "overhead", L))
        errs3 = {g: rng(host, g, "overhead", L, "p99", minus=base) for g in gws if base is not None and clean(host, g, "overhead", L)}
        any_err = any_err or any(errs3.values())
        bars(ax, gws, vals, lambda v: f"+{v:.1f} ms", notes, errs=errs3)
        tops.append(max([v for v in vals if v is not None] or [1]))
        ax.set_title(f"{L:,} req/s", fontsize=11, loc="left")
        ax.set_xlabel("added p99, ms")
    for ax in axes: ax.set_xlim(0, max(tops) * 1.45)   # one shared scale across rates
    finish(fig, "3-added-p99-latency.png", "Latency each gateway adds at the 99th percentile",
           f"Fixed request rate, 60 ms mock LLM, 1 KB requests, 60 s after warm-up. Gateway p99 minus direct-to-mock p99. {H}.",
           "All panels share one scale. Includes ~0.1-0.3 ms of in-AZ network that every gateway pays equally."
           + (" Whiskers show the lowest and highest of the repeated runs (direct baseline mean subtracted)." if any_err else ""))

# 4. Realistic: success vs rate
rr = sorted({int(r["load"]) for r in rows if r["scenario"] == "realistic"})
if rr:
    fig, ax = plt.subplots(figsize=(10, 4.8))
    for g in ["direct"] + gws:
        ys = [agg(host, g, "realistic", L, "success") for L in rr]
        if all(y is None for y in ys): continue
        ax.plot(range(len(rr)), [y if y is not None else float("nan") for y in ys], color=COLOR[g], lw=2,
                ls="--" if g == "direct" else "-", marker="o", ms=7, mec="white", mew=2, label=LABEL[g])
        for L, y in zip(rr, ys): rec("4-realistic-success", host=host, gateway=g, rate=L, value=y, unit="% success",
                                   streams=agg(host, g, "realistic", L, "peak_inflight"))
    ax.set_xticks(range(len(rr))); ax.set_xticklabels([f"{L:,} req/s" for L in rr]); ax.set_ylim(0, 105)
    ax.set_ylabel("successful requests, %"); ax.legend(frameon=False, loc="lower left", bbox_to_anchor=(0, 1.0), ncol=5)
    streams = [agg(host, "direct", "realistic", L, "peak_inflight") for L in rr]
    finish(fig, "4-realistic-success.png", "Streaming under load: share of requests that succeeded",
           f"Streaming responses of 0.5-5 s, 8 KB prompts, 1% injected 429/500 errors (so ~99% is the ceiling). {H}, 4 vCPU.",
           "Concurrent streams (direct): " + ", ".join(f"{L:,} req/s ~ {s:,.0f}" for L, s in zip(rr, streams) if s))

# 5. Long tail: percentile curve at the highest rate where every gateway shown is clean
def pcurve(path, key="latency_ms"):
    try: doc = json.load(open(path)); hb = doc[key]
    except Exception: return None
    ex = doc.get(key.replace("_ms", "_percentiles_ms"))
    if ex and all(k in ex for k in ("p50", "p90", "p99", "p99.9", "p99.99")):   # exact, written by newer bench
        return [50, 90, 99, 99.9, 99.99], [ex[k] for k in ("p50", "p90", "p99", "p99.9", "p99.99")]
    tot = sum(b["count"] for b in hb)
    if not tot: return None
    qs, out_, cum, i = [50, 90, 99, 99.9, 99.99], [], 0, 0
    bs = sorted(hb, key=lambda b: b["lo_ms"])
    for q in qs:
        while i < len(bs) and (cum + bs[i]["count"]) / tot * 100 < q: cum += bs[i]["count"]; i += 1
        out_.append(bs[min(i, len(bs) - 1)]["hi_ms"])
    return qs, out_
if rates:
    L = max(rates, key=lambda x: (sum(clean(host, g, "overhead", x) for g in gws), x))
    fig, ax = plt.subplots(figsize=(10, 4.8))
    for g in ["direct"] + gws:
        if g != "direct" and not clean(host, g, "overhead", L): continue
        c = pcurve(os.path.join(run, "histograms", f"{host}-{g}-overhead-{L}-r1.json"))
        if not c: continue
        ax.plot(range(len(c[0])), c[1], color=COLOR[g], lw=2, ls="--" if g == "direct" else "-", marker="o", ms=7, mec="white", mew=2, label=LABEL[g])
        for q, v in zip(*c): rec("5-long-tail", host=host, gateway=g, rate=L, percentile=q, value=v, unit="ms")
    ax.set_xticks(range(5)); ax.set_xticklabels(["p50", "p90", "p99", "p99.9", "p99.99"]); ax.set_yscale("log")
    ax.set_ylabel("latency, ms (log scale)"); ax.legend(frameon=False, loc="lower left", bbox_to_anchor=(0, 1.0), ncol=5)
    from matplotlib.ticker import FuncFormatter, LogLocator
    ax.yaxis.set_major_locator(LogLocator(base=10, subs=(1, 2, 5)))
    ax.yaxis.set_major_formatter(FuncFormatter(lambda v, _: f"{v:g}")); ax.yaxis.set_minor_formatter(FuncFormatter(lambda v, _: ""))
    finish(fig, "5-long-tail.png", f"The long tail at {L:,} requests per second",
           f"Latency percentiles from per-request histograms (exact percentiles; older runs fall back to histogram bucket edges). 60 ms mock LLM, 60 s. {H}. Clean runs only.")

# Grouped bars on ONE shared scale: gateways along the x axis, one bar per chip.
# A shared scale shows both comparisons at once: chip vs chip within a gateway, and gateway vs gateway.
CHIPCOLOR = ["#9DB7E0", "#1F4E9C", "#9AA0A6"]  # Graviton3, Graviton4, Intel (by host order)
def chip_groups(metric, fmt, name, title, sub, ylabel):
    groups, failed = [], []
    for g in gws:
        vals = [metric(h, g) for h in hosts]
        if all(v is None for v in vals): failed.append(g); continue
        groups.append((g, vals))
    fig, ax = plt.subplots(figsize=(10, 4.2))
    w = 0.8 / max(len(hosts), 1)
    for gi, (g, vals) in enumerate(groups):
        for hi, v in enumerate(vals):
            x = gi + (hi - (len(hosts) - 1) / 2) * w
            if v is None:
                ax.text(x, 0, "n/a", ha="center", va="bottom", fontsize=8, color=MUTED); continue
            ax.bar(x, v, width=w * 0.92, color=CHIPCOLOR[hi % len(CHIPCOLOR)], edgecolor="white", linewidth=1,
                   label=HOSTLABEL.get(hosts[hi], hosts[hi]).replace("\n", " ") if gi == 0 else None)
            ax.text(x, v, fmt(v), ha="center", va="bottom", fontsize=8.5)
    ax.set_xticks(range(len(groups))); ax.set_xticklabels([LABEL[g] for g, _ in groups], fontsize=11)
    ax.grid(axis="x", visible=False); ax.set_ylabel(ylabel)
    top = max([v for _, vals in groups for v in vals if v is not None] or [1])
    ax.set_ylim(0, top * 1.18)
    ax.legend(loc="upper left", frameon=False, ncol=len(hosts), fontsize=9)
    note = (f"Not shown: {', '.join(LABEL[g] for g in failed)}, which did not run cleanly at this rate on any chip." if failed else None)
    finish(fig, name, title, sub, note)

# 6. CPU per 1,000 req/s by chip, all gateways on one scale, at 2000 req/s
ref = 2000 if 2000 in rates else (rates[0] if rates else None)
if ref:
    def cpu_per_1k(h, g):
        v = (agg(h, g, "overhead", ref, "gw_avg_cpu") / 100) / (agg(h, g, "overhead", ref, "rps") / 1000) if clean(h, g, "overhead", ref) else None
        rec("6-cpu-per-1k", host=h, gateway=g, rate=ref, value=v, unit="vCPU per 1000 req/s")
        return v
    chip_groups(cpu_per_1k, lambda v: f"{v:.2f}", "6-cpu-per-1000rps.png", "CPU each gateway needs, by chip",
                f"Average gateway CPU at a steady {ref:,} req/s (60 ms mock, 1 KB), per 1,000 req/s. One shared scale.",
                "vCPU per 1,000 req/s (lower is better)")

# 7. Memory
if ref:
    vals, notes = [], {}
    for g in gws:
        v = agg(host, g, "overhead", ref, "gw_peak_mem_mib") if clean(host, g, "overhead", ref) else None
        if v is None: notes[g] = status(host, g, "overhead", ref)
        vals.append(v); rec("7-peak-memory", host=host, gateway=g, rate=ref, value=v, unit="MiB")
    fig, ax = plt.subplots(figsize=(10, 3.8))
    bars(ax, gws, vals, lambda v: f"{v:,.0f} MiB", notes); ax.set_xlabel("peak memory, MiB (lower is better)")
    ax.set_xlim(0, max([v for v in vals if v] or [1]) * 1.25)
    finish(fig, "7-peak-memory.png", "Memory each gateway used", f"Peak resident memory at a steady {ref:,} req/s, 60 ms mock, 1 KB. {H}.")

# 8. Annual resource cost (Kubernetes pods, HA)
def per_req(g):
    """vCPU-seconds per request and peak memory, from the highest clean overhead rate; else from saturation (lin 3000)."""
    for L in sorted(rates, reverse=True):
        if clean(host, g, "overhead", L):
            return (agg(host, g, "overhead", L, "gw_avg_cpu") / 100) / agg(host, g, "overhead", L, "rps"), agg(host, g, "overhead", L, "gw_peak_mem_mib"), f"measured at {L:,} req/s", L
    cpu, rps = agg(host, g, "lin", "3000", "gw_avg_cpu"), agg(host, g, "lin", "3000", "rps")
    if cpu and rps: return (cpu / 100) / rps, agg(host, g, "lin", "3000", "gw_peak_mem_mib"), f"from saturation ({rps:,.0f} req/s max)", rps
    return None
def mem_for(g, per_replica):
    """Peak memory measured at the smallest clean overhead rate >= the per-replica load (else the highest clean one)."""
    cands = [L for L in sorted(rates) if clean(host, g, "overhead", L)]
    for L in cands:
        if L >= per_replica: return agg(host, g, "overhead", L, "gw_peak_mem_mib")
    if cands: return agg(host, g, "overhead", cands[-1], "gw_peak_mem_mib")
    return agg(host, g, "lin", "3000", "gw_peak_mem_mib")
model = {}
for g in gws:
    pr = per_req(g)
    if not pr: continue
    cps, mem, how, cap = pr
    for R in TRAFFIC:
        cores = cps * R * HEADROOM * ZONE_FACTOR
        # never assume one replica carries more than we saw it carry cleanly (saturation basis: 80% of max)
        per_cap = cap if how.startswith("measured") else cap * 0.8
        replicas = max(MIN_REPLICAS, math.ceil(cores / REPLICA_VCPU), math.ceil(R * ZONE_FACTOR / per_cap))
        replicas = math.ceil(replicas / ZONES) * ZONES   # spread evenly across the zones
        gb = replicas * (mem_for(g, R / (replicas * (ZONES - 1) / ZONES)) or 0) * HEADROOM / 1024
        cost = (cores * VCPU_HR + gb * GB_HR) * HOURS
        model[(g, R)] = (cost, cores, replicas, gb)
        rec("8-annual-cost", host=host, gateway=g, traffic=R, value=round(cost, 2), unit="US$/yr", vcpu=round(cores, 2), replicas=replicas, mem_gb=round(gb, 2), basis=how)
if model:
    fig, axes = plt.subplots(1, len(TRAFFIC), figsize=(3.6 * len(TRAFFIC), 3.9))
    for ax, R in zip(axes, TRAFFIC):
        vals = [model.get((g, R), (None,))[0] for g in gws]
        bars(ax, gws, vals, lambda v: f"${v:,.0f}")
        ax.set_xlim(0, max([v for v in vals if v] or [1]) * 1.5); ax.set_title(f"{R:,} req/s", fontsize=11, loc="left")
        ax.set_xticks([]);
        if R != TRAFFIC[0]: ax.set_yticklabels([])
    finish(fig, "8-annual-cost.png", "Yearly cost of the gateway's own CPU and memory",
           f"Kubernetes pods on Graviton4 (US${VCPU_HR}/vCPU-hr, US${GB_HR}/GB-hr, Sydney on-demand). Replicas in {ZONES} availability zones, "
           f"sized so the cluster still carries all traffic with one zone down, plus {int((HEADROOM-1)*100)}% headroom. CPU per request measured on {H}. Each panel has its own scale.",
           "Gateway resources only: no cluster, nodes' spare capacity, load balancer, licences, logging or LLM costs. Linear scaling assumed beyond the tested rate.")

# 9. Cost per billion requests by chip (pay for CPU used, at instance price per vCPU), one shared scale
PRICE = {r["host"]: f(r["price_hr"]) for r in rows}
VCPU = 4
if ref:
    def cost_per_billion(h, g):
        if clean(h, g, "overhead", ref) and PRICE.get(h):
            cps = (agg(h, g, "overhead", ref, "gw_avg_cpu") / 100) / agg(h, g, "overhead", ref, "rps")
            v = cps * PRICE[h] / VCPU / 3600 * 1e9
        else: v = None
        rec("9-cost-per-billion", host=h, gateway=g, rate=ref, value=v, unit="US$ per 1B requests (CPU only)")
        return v
    chip_groups(cost_per_billion, lambda v: f"${v:,.2f}", "9-cost-per-billion-by-chip.png", "Graviton vs Intel: CPU cost per billion requests",
                f"Gateway CPU used at {ref:,} req/s x the instance's on-demand price per vCPU (Sydney). One shared scale.",
                "US$ per billion requests (lower is better)")

# 10. Anthropic Messages API (/v1/messages): Lin's method + p99 at 3,000 req/s, with LiteLLM's Rust gateway
if any(r["scenario"] == "linanthropic" for r in rows):
    rust = any(r["gateway"] == "litellm" and r.get("litellm_path") == "rust-gateway" for r in rows)
    lab = dict(LABEL); lab["litellm"] = "LiteLLM (Rust gateway)" if rust else "LiteLLM (Python path)"
    ag = [g for g in GW if any(r["gateway"] == g and r["scenario"] == "linanthropic" for r in rows)]
    fig, (a1, a2) = plt.subplots(1, 2, figsize=(12, 4.2))
    for ax, load, col, fmt, xl in ((a1, "max", "rps", lambda v: f"{v:,.0f}", "requests per second (higher is better)"),
                                   (a2, "3000", "p99", lambda v: f"{v:.1f} ms", "p99 at a steady 3,000 req/s, ms (lower is better)")):
        vals = [agg(host, g, "linanthropic", load, col) for g in ag]
        for g, v in zip(ag, vals): rec("10-messages-api", host=host, gateway=g, load=load, metric=col, value=v)
        for i, (g, v) in enumerate(zip(ag, vals)):
            if v is None: continue
            ax.barh(i, v, color=COLOR[g], height=0.62, edgecolor="white", linewidth=2); ax.text(v, i, "  " + fmt(v), va="center", fontsize=9, color=INK)
        ax.set_yticks(range(len(ag))); ax.set_yticklabels([lab[g] for g in ag]); ax.set_ylim(len(ag) - 0.35, -0.6)
        ax.grid(axis="y", visible=False); ax.set_xlim(0, max(v for v in vals if v) * 1.3); ax.set_xlabel(xl)
        ax.set_title("Max throughput  (\u2191 higher is better)" if load == "max" else "Latency at 3,000 req/s  (\u2193 lower is better)", fontsize=11, loc="left", color=INK)
        if load == "max":
            from matplotlib.ticker import FuncFormatter, MaxNLocator
            ax.xaxis.set_major_locator(MaxNLocator(5)); ax.xaxis.set_major_formatter(FuncFormatter(lambda v, _: f"{v/1000:.0f}k" if v else "0"))
    d = agg(host, "direct", "linanthropic", "max", "rps")
    finish(fig, "10-messages-api.png", "Anthropic Messages API (/v1/messages), including LiteLLM's Rust gateway",
           f"Lin Sun's method on /v1/messages: fortio, 32 connections, instant mock, 1 KB. {H}, 4 vCPU. Mean of 3 runs.",
           (f"Direct to the mock: {d:,.0f} req/s. " if d else "") + ("LiteLLM 1.112.2 with LITELLM_RUST_FIRST=1; every request answered by its Rust gateway (from its logs)." if rust else ""))

# chart-data.csv + summary.md
keys = sorted({k for d in data for k in d}, key=lambda k: (k != "chart", k))
with open(os.path.join(out, "chart-data.csv"), "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=keys); w.writeheader(); w.writerows(data)
with open(os.path.join(out, "summary.md"), "w") as fh:
    fh.write(f"# Summary for {os.path.basename(run)} (charts use {host})\n\n")
    for t, d in summary: fh.write(f"## {t}\n\n" + "\n".join(f"- {k}: {v}" for k, v in d.items()) + "\n\n")
    if model:
        fh.write("## Yearly gateway resource cost (US$, HA, Graviton4 pod pricing)\n\n| Gateway | " + " | ".join(f"{R:,} req/s" for R in TRAFFIC) + " | Basis |\n|---|" + "---|" * (len(TRAFFIC) + 1) + "\n")
        for g in gws:
            pr = per_req(g)
            if not pr: continue
            fh.write(f"| {LABEL[g]} | " + " | ".join(f"${model[(g, R)][0]:,.0f} ({model[(g, R)][1]:.1f} vCPU, {model[(g, R)][2]} replicas)" for R in TRAFFIC) + f" | {pr[2]} |\n")
        fh.write(f"\nModel: vCPU = CPU-seconds per request x req/s x {HEADROOM} headroom x {ZONES}/{ZONES-1} (one zone down); replicas = a multiple of {ZONES} (one per zone), at least vCPU / {REPLICA_VCPU} and req/s x {ZONES}/{ZONES-1} / highest clean rate one replica sustained; memory = replicas x peak memory measured at the per-replica load with one zone down x {HEADROOM}.\n")
    fh.write("\n## Status of every gateway test on " + host + "\n\n| Scenario | Load | " + " | ".join(LABEL[g] for g in gws) + " |\n|---|---|" + "---|" * len(gws) + "\n")
    for s in ["lin", "overhead", "realistic", "largeprompt", "anthropic"]:
        for L in sorted({r["load"] for r in rows if r["scenario"] == s}, key=lambda x: (x != "max", int(x) if x.isdigit() else 0)):
            fh.write(f"| {s} | {L} | " + " | ".join(status(host, g, s, L) for g in gws) + " |\n")
print("wrote", out)
