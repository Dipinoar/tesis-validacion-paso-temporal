"""Recalcula de forma independiente los contrastes de la campaña de nominación."""
import numpy as np
import pandas as pd
from scipy import stats

from rutas import TABLAS, INTERMEDIOS
PRIM = TABLAS / "nominacion" / "tablas"
df = pd.read_parquet(INTERMEDIOS / "c3_outcomes.parquet")
df["Y"] = 1000.0 * df["intercommunity_infections"].astype(float) / df["N"]
df["V"] = 1000.0 * df["susceptible_to_infectious"].astype(float) / df["N"]
df["SEL"] = 1000.0 * df["selected_unique_nodes"].astype(float) / df["N"]
df["EVER"] = 1000.0 * df["ever_infected"].astype(float) / df["N"]
code = {"degree_egos": "D", "random_same_egos": "E", "acquaintance_nominees": "K",
        "random_same_nominees": "C", "acquaintance_single_name": "U",
        "random_same_single_name_nominees": "RU", "population_random": "P", "none": "none"}
df["pol"] = df["policy"].map(code)
df["familia"] = df["profile_id"].str.replace(r"_mix\d+", "", regex=True)
df["mezcla"] = df["profile_id"].str.extract(r"mix(\d+)").astype(int)[0] / 100
blk = ["graph_id", "l", "d"]

# Tabla ancha por bloque y celda (m,q)
act = df[df["pol"].isin(["D", "E", "K", "C", "U", "RU"])]
wide = act.pivot_table(index=blk + ["m_ppm", "q_ppm"], columns="pol", values="Y").reset_index()
widev = act.pivot_table(index=blk + ["m_ppm", "q_ppm"], columns="pol", values="V").reset_index()
P = df[df["pol"] == "P"][blk + ["q_ppm", "Y", "V"]].rename(columns={"Y": "P", "V": "PV"})
ctrl = df[df["pol"] == "none"][blk + ["Y"]].rename(columns={"Y": "none"})
wide = wide.merge(P[blk + ["q_ppm", "P"]], on=blk + ["q_ppm"], how="left").merge(ctrl, on=blk, how="left")
meta = df.drop_duplicates("graph_id")[["graph_id", "profile_id", "N", "familia", "mezcla"]]
wide = wide.merge(meta, on="graph_id")
print("bloques x celdas:", wide.shape, "celdas:", wide.groupby(["m_ppm", "q_ppm"]).ngroups)

wide["eta"] = wide["U"] - wide["K"]
wide["a_K"] = wide["D"] - wide["K"]
wide["a_U"] = wide["D"] - wide["U"]
for p in ["D", "K", "U"]:
    wide[f"P_{p}"] = wide["P"] - wide[p]
wide["ordenD"] = wide["D"] - wide["E"]   # orden por grado
wide["conj"] = wide["E"] - wide["C"]     # conjunto y relleno
wide["ordenK"] = wide["C"] - wide["K"]   # orden de nominación
wide.to_parquet(INTERMEDIOS / "c3_wide.parquet")

CONTR = ["eta", "a_K", "a_U"]

def catalogo(w, col, pesos=None):
    """Media equiponderada de estratos, EE y gl de Welch-Satterthwaite."""
    g = w.groupby(["profile_id", "N", "graph_id"])[col].mean().reset_index()
    s = g.groupby(["profile_id", "N"])[col].agg(["mean", "var", "count"])
    H = len(s)
    wts = np.full(H, 1.0 / H) if pesos is None else pesos(s.index)
    est = float(np.sum(wts * s["mean"]))
    v = wts ** 2 * s["var"] / s["count"]
    se = float(np.sqrt(v.sum()))
    gl = float(v.sum() ** 2 / np.sum(v ** 2 / (s["count"] - 1)))
    return est, se, gl

rows = []
for (m, q), w in wide.groupby(["m_ppm", "q_ppm"]):
    principal = (m == 100000 and q == 75000)
    alpha = 0.04 / 3 if principal else 0.01 / 120
    for c in CONTR:
        est, se, gl = catalogo(w, c)
        t = stats.t.ppf(1 - alpha / 2, gl)
        rows.append(dict(m_ppm=m, q_ppm=q, contraste=c, mi_est=est, mi_ee=se, mi_gl=gl, mi_li=est - t * se, mi_ls=est + t * se))
mine = pd.DataFrame(rows)
ref = pd.read_csv(f"{PRIM}/intervalos_123.csv")
cmp_ = mine.merge(ref, on=["m_ppm", "q_ppm", "contraste"])
print("intervalos comparados:", len(cmp_))
for a, b in [("mi_est", "estimacion"), ("mi_ee", "ee"), ("mi_gl", "gl"), ("mi_li", "li"), ("mi_ls", "ls")]:
    print(f"  max |{a} - {b}| = {np.max(np.abs(cmp_[a] - cmp_[b])):.3e}")
mine.to_csv(INTERMEDIOS / "c3_intervalos_mios.csv", index=False)

# Celda principal: cargas y beneficios frente al sorteo
w = wide[(wide.m_ppm == 100000) & (wide.q_ppm == 75000)]
print("\nCelda principal m=10 %, q=7,5 %")
for c in ["D", "K", "U", "P", "E", "C", "RU", "none"]:
    print(f"  carga {c}: {catalogo(w, c)[0]:.2f}")
for c in ["P_D", "P_K", "P_U"]:
    e = catalogo(w, c)[0]
    print(f"  {c}: {e:.2f}  ({100*e/catalogo(w,'P')[0]:.2f} % de P)")
print("  a_K relativo a D: %.3f %%" % (100 * catalogo(w, "a_K")[0] / catalogo(w, "D")[0]))
for c in ["ordenD", "conj", "ordenK"]:
    print(f"  {c}: {catalogo(w, c)[0]:.2f}")

# Por familia y por mezcla (absoluto y relativo a la carga de D)
print("\nCelda principal por familia y mezcla (D-K, D-U, U-K; y D-K como % de D)")
gm = w.groupby(["familia", "mezcla", "profile_id", "N", "graph_id"])[["a_K", "a_U", "eta", "D", "K", "P"]].mean().reset_index()
for keys in [["familia"], ["mezcla"], ["familia", "mezcla"]]:
    t = gm.groupby(keys)[["a_K", "a_U", "eta", "D", "P"]].mean()
    t["a_K_%D"] = 100 * t["a_K"] / t["D"]
    t["P-D_%P"] = 100 * (t["P"] - t["D"]) / t["P"]
    print(t.round(3).to_string())

# Sensibilidad al peso de Poisson
def pesos_poisson(wp):
    def f(idx):
        fam = np.array([p.rsplit("_mix", 1)[0] for p, n in idx])
        out = np.where(fam == "poisson", wp / 10, (1 - wp) / 2 / 10)
        return out
    return f
for wp in [1/3, 0.5, 0.5362, 0.5382, 0.6]:
    print(f"  peso Poisson {wp:.4f}: D-K={catalogo(w,'a_K',pesos_poisson(wp))[0]:+.3f}  D-U={catalogo(w,'a_U',pesos_poisson(wp))[0]:+.3f}")

# Heterogeneidad real entre grafos de U-K y D-K (componentes de varianza dentro de estrato)
print("\nComponentes de varianza dentro de estrato (celda principal)")
for c in ["eta", "a_K"]:
    b = w[["profile_id", "N", "graph_id", c]]
    g = b.groupby(["profile_id", "N", "graph_id"])[c].agg(["mean", "var", "count"]).reset_index()
    ruido = (g["var"] / g["count"])              # varianza MC de la media del grafo (4 bloques)
    s = g.groupby(["profile_id", "N"]).agg(var_medias=("mean", "var"), ruido=("var", lambda x: np.mean(x) / 4))
    tau2 = (s["var_medias"] - s["ruido"])
    print(f"  {c}: var entre medias de grafo (media estratos)={s['var_medias'].mean():.4f}; "
          f"ruido MC esperado={s['ruido'].mean():.4f}; tau2 medio={tau2.mean():.4f}; "
          f"estratos con tau2>0: {(tau2>0).sum()}/30")
    print(f"     grafos con |media|>1: {(g['mean'].abs()>1).sum()} de {len(g)}")
    q = g["mean"].quantile([0.1, 0.5, 0.9]).round(3).to_dict()
    print("     cuantiles 10/50/90 de medias por grafo:", q)

# Personas distintas protegidas y alguna vez activas
sel = df[(df.m_ppm == 100000) & (df.q_ppm == 75000) & df.pol.isin(["D", "K", "U"])]
print("\nDistintos protegidos y alguna vez activos por mil (equiponderado):")
for p in ["D", "K", "U"]:
    x = sel[sel.pol == p].groupby(["profile_id", "N", "graph_id"])[["SEL", "EVER"]].mean().groupby(["profile_id", "N"]).mean().mean()
    print(f"  {p}: protegidos distintos={x['SEL']:.2f}, alguna vez activos={x['EVER']:.2f}")
