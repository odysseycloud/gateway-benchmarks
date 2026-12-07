"""Chart 12: yearly cost on Kubernetes vs dedicated EC2, highly available across 3 zones (Graviton4, Sydney on-demand).
Figures are from the article's cost model: 5,000 req/s fixed rate (results/ec2-20261207-002934, LiteLLM Rust from
ec2-20261207-005759) and clean streaming at 4,000 req/s (results/scaling-20261207)."""
import os, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
INK, MUTED, GRID = "#1f2328", "#5b616b", "#e6e8eb"
K8S, EC2 = "#257de0", "#9AA0A6"
GW = ["agentgateway", "Bifrost", "Agent Router", "LiteLLM\nRust gateway*"]
PANELS = [("5,000 req/s, 60 ms model", [638, 1880, 2360, 4609], [1364, 2728, 5456, 10911]),
          ("Streaming 4,000 req/s, clean", [3826, 10631, 11600, 8869], [5456, 21823, 21823, 10911])]
plt.rcParams.update({"font.family": "DejaVu Sans", "axes.edgecolor": GRID, "axes.labelcolor": MUTED,
                     "xtick.color": MUTED, "ytick.color": MUTED, "axes.spines.top": False, "axes.spines.right": False})
fig, axes = plt.subplots(1, 2, figsize=(12, 4.6), sharey=True); w = 0.38
for ax, (title, k8s, ec2) in zip(axes, PANELS):
    for i, (a, b) in enumerate(zip(k8s, ec2)):
        ax.bar(i - w/2, a, w*0.95, color=K8S, label="Kubernetes (shared nodes)" if i == 0 else None)
        ax.bar(i + w/2, b, w*0.95, color=EC2, label="Dedicated EC2 instances" if i == 0 else None)
        ax.text(i - w/2, a, f"${a:,.0f}", ha="center", va="bottom", fontsize=8, color=INK)
        ax.text(i + w/2, b, f"${b:,.0f}", ha="center", va="bottom", fontsize=8, color=INK)
    ax.set_xticks(range(len(GW))); ax.set_xticklabels(GW, fontsize=9); ax.set_title(title, fontsize=11, loc="left", color=INK, fontweight="bold")
    ax.grid(axis="y", color=GRID); ax.set_axisbelow(True)
    ax.yaxis.set_major_formatter(matplotlib.ticker.FuncFormatter(lambda v, _: f"${v/1000:.0f}k" if v else "$0"))
axes[0].set_ylabel("US$ per year"); axes[0].legend(loc="upper left", frameon=False, fontsize=9)
fig.suptitle("Yearly cost: Kubernetes vs dedicated EC2", x=0.01, ha="left", fontsize=14, fontweight="bold", color=INK, y=0.995)
fig.text(0.01, 0.935, "Highly available: 3 zones, sized to carry all traffic with one zone down, +30% headroom. Graviton4, Sydney on-demand. One shared scale.", ha="left", va="top", fontsize=9.5, color=MUTED)
fig.text(0.99, 0.985, "↓ Lower is better", ha="right", va="top", fontsize=10, fontweight="bold", color="white", bbox=dict(boxstyle="round,pad=0.35", fc="#1E7B4F", ec="none"))
fig.text(0.01, 0.01, "* /v1/messages only. Not shown: LiteLLM's Python path, US\\$46,239 on Kubernetes and US\\$54,557 on dedicated instances at 5,000 req/s, and not clean when streaming.\n"
         "Kubernetes = the gateway's share of shared nodes; cluster, control-plane fee and spare node capacity not included.", ha="left", va="bottom", fontsize=8, color=MUTED)
fig.tight_layout(rect=(0, 0.08, 1, 0.9))
out = os.path.join(os.path.dirname(__file__), "..", "results", "scaling-20261207", "12-cost-k8s-vs-ec2.png")
fig.savefig(out, dpi=200, facecolor="white"); print("wrote", os.path.normpath(out))
