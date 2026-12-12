"""Recalcula los contrastes del refinamiento temporal y evalúa el sesgo del paso en niveles y contrastes."""
import numpy as np
import pandas as pd
from scipy import stats

from rutas import TABLAS
T = TABLAS / "refinamiento" / "tablas"
d = pd.read_csv(f"{T}/desenlaces_pareados.csv")
d["Y"] = 1000.0 * d.intercommunity_infections / d.N
code = {"degree_egos": "D", "acquaintance_nominees": "K", "acquaintance_single_name": "U", "population_random": "P"}
d["pol"] = d.policy.map(code)
print(d.pol.value_counts().to_dict(), d.time_step.value_counts().to_dict())
blk = ["graph_id", "profile_id", "N", "l", "d", "time_step", "q_ppm"]
w = d.pivot_table(index=blk, columns="pol", values="Y").reset_index()

contr = [(50000, "D", "K"), (50000, "D", "U"), (75000, "U", "K"), (75000, "P", "D"), (75000, "P", "K"),
         (75000, "P", "U"), (100000, "D", "K"), (100000, "D", "U")]
alpha = 0.05 / 16

def cat(x, col):
    g = x.groupby(["profile_id", "N", "graph_id"])[col].mean().reset_index()
    s = g.groupby(["profile_id", "N"])[col].agg(["mean", "var", "count"])
    v = s["var"] / s["count"] / len(s) ** 2
    return s["mean"].mean(), np.sqrt(v.sum()), v.sum() ** 2 / np.sum(v ** 2 / (s["count"] - 1))

ref = pd.read_csv(f"{T}/contrastes_por_malla.csv")
print("\nContrastes del refinamiento temporal recalculados")
for q, a, b in contr:
    out = []
    for dt in [0.025, 0.0125, 0.00625]:
        x = w[(w.time_step == dt) & (w.q_ppm == q)].copy()
        x["c"] = x[a] - x[b]
        est, se, gl = cat(x, "c")
        t = stats.t.ppf(1 - alpha / 2, gl)
        out.append(f"{est:+.3f}" + ("" if dt == 0.025 else f" [{est - t*se:+.3f}; {est + t*se:+.3f}]"))
    print(f"  q={q/1e4:>4}% {a}-{b}: " + " | ".join(out))

# Sesgo del paso en los niveles absolutos (no solo en contrastes)
print("\nNiveles medios por malla (cruces por mil) y cambio relativo al paso más fino")
for q in [50000, 75000, 100000]:
    for p in ["D", "K", "U", "P"]:
        vals = []
        for dt in [0.025, 0.0125, 0.00625]:
            x = w[(w.time_step == dt) & (w.q_ppm == q)]
            if p in x and x[p].notna().any():
                vals.append(cat(x.dropna(subset=[p]), p)[0])
        if len(vals) == 3:
            print(f"  q={q/1e4:>4}% {p}: " + "  ".join(f"{v:8.2f}" for v in vals) +
                  f"   (0,025 vs 0,00625: {vals[0]-vals[2]:+.2f}; {100*(vals[0]-vals[2])/vals[2]:+.2f} %)")
# Extrapolación de Richardson (orden 1) de U-K y D-K
print("\nExtrapolación de Richardson (orden 1) con 0,0125 y 0,00625")
for q, a, b in contr:
    e = []
    for dt in [0.0125, 0.00625]:
        x = w[(w.time_step == dt) & (w.q_ppm == q)].copy(); x["c"] = x[a] - x[b]; e.append(cat(x, "c")[0])
    print(f"  q={q/1e4:>4}% {a}-{b}: Richardson = {2*e[1]-e[0]:+.3f}")
