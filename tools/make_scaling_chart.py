"""Chart 11: highest clean streaming rate per gateway by instance size (Graviton4, 7 Dec 2026 runs).
Values come from the runs listed in results/scaling-20261207/README.md. A '+' means the gateway was still
clean at the highest rate we ran on that size, so its real ceiling is higher."""
import os, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
INK, MUTED, GRID = "#1f2328", "#5b616b", "#e6e8eb"
COLOR = {"agentgateway": "#257de0", "bifrost": "#f47230", "agentrouter": "#8e5bd0", "litellm-rust": "#00b894"}
LABEL = {"agentgateway": "agentgateway", "bifrost": "Bifrost", "agentrouter": "Agent Router", "litellm-rust": "LiteLLM Rust gateway*"}
SIZES = ["4 vCPU\n6 GB", "8 vCPU\n14 GB", "16 vCPU\n28 GB"]
# (value, ceiling reached?)
DATA = {"agentgateway": [(2000, False), (4000, False), (8000, False)],
        "bifrost":      [(1000, True), (1000, True), (1000, True)],
        "agentrouter":  [(1000, True), (2000, True), (4000, True)],
        "litellm-rust": [(1000, True), (2000, True), (4000, True)]}
plt.rcParams.update({"font.family": "DejaVu Sans", "axes.edgecolor": GRID, "axes.labelcolor": MUTED,
                     "xtick.color": MUTED, "ytick.color": MUTED, "axes.spines.top": False, "axes.spines.right": False})
fig, ax = plt.subplots(figsize=(10, 4.6)); w = 0.2
for gi, g in enumerate(DATA):
    for si, (v, reached) in enumerate(DATA[g]):
        x = si + (gi - 1.5) * w
        ax.bar(x, v, width=w * 0.92, color=COLOR[g], label=LABEL[g] if si == 0 else None, edgecolor="white", linewidth=1)
        ax.text(x, v, f"{v:,}" + ("" if reached else "+"), ha="center", va="bottom", fontsize=8.5, color=INK)
ax.set_xticks(range(len(SIZES))); ax.set_xticklabels(SIZES); ax.set_ylim(0, 9200)
ax.set_ylabel("streamed requests per second, clean"); ax.grid(axis="y", color=GRID); ax.set_axisbelow(True)
ax.legend(loc="upper left", frameon=False, ncol=4, fontsize=9)
fig.suptitle("Highest rate each gateway streamed cleanly, by instance size", x=0.01, ha="left", fontsize=14, fontweight="bold", color=INK, y=0.995)
fig.text(0.01, 0.935, "Graviton4, streamed answers of 0.5 to 5 s, 1% injected errors. Clean = as many requests served as direct, no crash, p99 close to direct.", ha="left", va="top", fontsize=9.5, color=MUTED)
fig.text(0.99, 0.985, "↑ Higher is better", ha="right", va="top", fontsize=10, fontweight="bold", color="white", bbox=dict(boxstyle="round,pad=0.35", fc="#1E7B4F", ec="none"))
fig.text(0.01, 0.01, "+ = still clean at the highest rate we ran on that size. * /v1/messages only; it retries errors by default. LiteLLM's Python path was not clean at any rate tested.\n"
         "Bifrost stayed at about 1,900 req/s on every size, even with its concurrency settings raised; at 2,000 its p99 doubled.", ha="left", va="bottom", fontsize=8, color=MUTED)
fig.tight_layout(rect=(0, 0.08, 1, 0.9))
out = os.path.join(os.path.dirname(__file__), "..", "results", "scaling-20261207", "11-streaming-by-size.png")
fig.savefig(out, dpi=200, facecolor="white"); print("wrote", os.path.normpath(out))
