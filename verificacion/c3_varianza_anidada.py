"""Componentes de varianza anidados (grafo / observación / dinámica) en la celda principal."""
import numpy as np
import pandas as pd
from rutas import INTERMEDIOS

w = pd.read_parquet(INTERMEDIOS / "c3_wide.parquet")
w = w[(w.m_ppm == 100000) & (w.q_ppm == 75000)]
for c in ["eta", "a_K"]:
    x = w[["profile_id", "N", "graph_id", "l", "d", c]]
    # Dentro de observación: 2 réplicas dinámicas -> varianza dinámica
    ol = x.groupby(["profile_id", "N", "graph_id", "l"])[c].agg(["mean", "var"]).reset_index()
    s2_e = ol["var"].mean()                       # sigma_e^2 (1 gl por observación)
    # Entre observaciones dentro de grafo: var de medias de observación = sigma_o^2 + sigma_e^2/2
    gl = ol.groupby(["profile_id", "N", "graph_id"])["mean"].agg(["mean", "var"]).reset_index()
    s2_o = max(gl["var"].mean() - s2_e / 2, 0.0)
    ruido = s2_o / 2 + s2_e / 4                   # varianza MC de la media de un grafo
    # Entre grafos dentro de estrato: var de medias de grafo = tau^2 + ruido
    vb = gl.groupby(["profile_id", "N"])["mean"].var().mean()
    tau2 = vb - ruido
    print(f"{c}: sigma_e^2={s2_e:.4f} sigma_o^2={s2_o:.4f} ruido_media_grafo={ruido:.4f} "
          f"var_entre_grafos={vb:.4f} tau^2={tau2:.4f} (DE tau={np.sqrt(max(tau2,0)):.3f}); "
          f"fracción ruido={ruido/vb:.2%}")
    if c == "eta":
        from scipy import stats
        mu = x[c].mean(); t = np.sqrt(max(tau2, 0))
        p = stats.norm.sf((1 - mu) / t) + stats.norm.cdf((-1 - mu) / t) if t > 0 else 0
        print(f"   Proporción esperada de grafos con |eta_g|>1 bajo normalidad: {p:.3%} (~{960*p:.0f} grafos)")
