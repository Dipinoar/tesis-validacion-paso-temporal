"""Recalcula grado menos nominación (capítulo 5) y su descomposición desde los desenlaces crudos de saturación."""
import glob, os
import numpy as np
import pandas as pd
from scipy import stats

from rutas import SATURACION as BASE
files = sorted(glob.glob(os.path.join(BASE, "graph_*", "outcomes.parquet")))
print("archivos", len(files))
probe = pd.read_parquet(files[0])
cols = [c for c in ["graph_id", "profile_id", "N", "l", "d", "policy", "m_ppm", "q_ppm",
                    "intercommunity_infections", "susceptible_to_infectious", "time_step", "final_horizon_step"] if c in probe.columns]
df = pd.concat([pd.read_parquet(f, columns=cols) for f in files], ignore_index=True)
print(df.shape, df.policy.value_counts().to_dict())
print("time_step", df.time_step.unique(), "H", df.final_horizon_step.unique())
df["Y"] = 1000.0 * df.intercommunity_infections.astype(float) / df.N
code = {"degree_egos": "D", "random_same_egos": "E", "acquaintance_nominees": "K",
        "random_same_nominees": "C", "population_random": "P", "none": "none"}
df["pol"] = df.policy.map(code)
blk = ["graph_id", "l", "d"]
act = df[df.pol.isin(["D", "E", "K", "C"])]
w = act.pivot_table(index=blk + ["m_ppm", "q_ppm"], columns="pol", values="Y").reset_index()
P = df[df.pol == "P"][blk + ["q_ppm", "Y"]].rename(columns={"Y": "P"})
w = w.merge(P, on=blk + ["q_ppm"], how="left")
meta = df.drop_duplicates("graph_id")[["graph_id", "profile_id", "N"]]
w = w.merge(meta, on="graph_id")
w["DK"] = w.D - w.K

def cat(x, col):
    g = x.groupby(["profile_id", "N", "graph_id"])[col].mean().reset_index()
    s = g.groupby(["profile_id", "N"])[col].agg(["mean", "var", "count"])
    v = s["var"] / s["count"] / len(s) ** 2
    est = s["mean"].mean(); se = np.sqrt(v.sum()); gl = v.sum() ** 2 / np.sum(v ** 2 / (s["count"] - 1))
    return est, se, gl, g

t12 = stats.t.ppf(1 - 0.05 / (2 * 12), 1000)  # gl grandes: referencia aproximada
print("\nCarga y grado menos nominación recalculados (m=10 %):")
for q in [50000, 60000, 75000, 90000, 95000, 100000]:
    x = w[(w.m_ppm == 100000) & (w.q_ppm == q)]
    est, se, gl, g = cat(x, "DK")
    t = stats.t.ppf(1 - 0.05 / (2 * 12), gl)
    print(f"  q={q/1e4:>4}%  D={cat(x,'D')[0]:.2f} K={cat(x,'K')[0]:.2f} P={cat(x,'P')[0]:.2f} "
          f"D-K={est:+.2f} [{est-t*se:.2f}; {est+t*se:.2f}] gl={gl:.0f}  grafos K mejor={int((g.DK>0).sum())}/960")
