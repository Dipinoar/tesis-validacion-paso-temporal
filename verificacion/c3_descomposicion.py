"""Verifica la descomposición de cada contraste en volumen y fracción en las 41 celdas de la campaña de nominación."""
import numpy as np
import pandas as pd
from rutas import INTERMEDIOS

df = pd.read_parquet(INTERMEDIOS / "c3_outcomes.parquet")
df["Y"] = 1000.0 * df.intercommunity_infections.astype(float) / df.N
df["V"] = 1000.0 * df.susceptible_to_infectious.astype(float) / df.N
code = {"degree_egos": "D", "acquaintance_nominees": "K", "acquaintance_single_name": "U"}
df = df[df.policy.isin(code)].copy()
df["pol"] = df.policy.map(code)
blk = ["graph_id", "profile_id", "N", "l", "d", "m_ppm", "q_ppm"]
Y = df.pivot_table(index=blk, columns="pol", values="Y")
V = df.pivot_table(index=blk, columns="pol", values="V")
print("bloques con V=0:", int((V <= 0).sum().sum()))
p = Y / V

def eqw(s):
    g = s.groupby(level=["profile_id", "N", "graph_id"]).mean()
    return g.groupby(level=["profile_id", "N"]).mean().mean()

rows = []
for (a, b) in [("D", "K"), ("D", "U"), ("U", "K")]:
    vol = (p[a] + p[b]) / 2 * (V[a] - V[b])
    fra = (V[a] + V[b]) / 2 * (p[a] - p[b])
    tot = Y[a] - Y[b]
    assert np.allclose(vol + fra, tot)
    t = pd.DataFrame({"tot": tot, "vol": vol, "fra": fra})
    for (m, q), x in t.groupby(level=["m_ppm", "q_ppm"]):
        rows.append(dict(c=f"{a}-{b}", m=m, q=q, tot=eqw(x.tot), vol=eqw(x.vol), fra=eqw(x.fra)))
r = pd.DataFrame(rows)
r["vol_domina"] = (np.sign(r.vol) == np.sign(r.tot)) & (r.vol.abs() > r.fra.abs())
print(r.groupby("c").vol_domina.agg(["sum", "count"]).to_string())
print(r[(r.m == 100000) & (r.q.isin([75000, 100000]))].round(3).to_string(index=False))
print("\nCeldas D-K/D-U donde el volumen NO domina:")
print(r[(r.c != "U-K") & ~r.vol_domina].round(3).to_string(index=False))
