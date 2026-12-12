"""¿Predice un rasgo observable durante el reclutamiento el signo de D-K por grafo?"""
import glob, os
import numpy as np
import pandas as pd

from rutas import NOMINACION as BASE, INTERMEDIOS
cols = ["graph_id", "profile_id", "N", "l", "episode", "m_ppm", "interviews", "ego_score_count", "ego_score_sum",
        "ego_score_sum_sq", "duplicate_nominations", "first_name_repeat_mentions", "first_name_mentions"]
files = sorted(glob.glob(os.path.join(BASE, "graph_*", "observation_episodes.parquet")))
obs = pd.concat([pd.read_parquet(f, columns=cols) for f in files], ignore_index=True)
obs = obs[obs.m_ppm == 100000]
mu = obs.ego_score_sum / obs.ego_score_count
var = obs.ego_score_sum_sq / obs.ego_score_count - mu ** 2
obs["cv_obs"] = np.sqrt(var) / mu
obs["rep_rate"] = obs.first_name_repeat_mentions / obs.first_name_mentions
feat = obs.groupby("graph_id")[["cv_obs", "rep_rate"]].mean().reset_index()

w = pd.read_parquet(INTERMEDIOS / "c3_wide.parquet")
w = w[(w.m_ppm == 100000) & (w.q_ppm == 75000)]
gm = w.groupby(["graph_id", "familia", "mezcla"])[["a_K", "D"]].mean().reset_index().merge(feat, on="graph_id")
print(gm.groupby("familia")[["cv_obs", "rep_rate", "a_K"]].describe().round(3).T.to_string())
# Umbral simple sobre el CV observado
best = None
for thr in np.unique(np.round(gm.cv_obs, 4)):
    pred = np.where(gm.cv_obs > thr, 1, -1)
    acc = np.mean(pred == np.sign(gm.a_K))
    if best is None or acc > best[1]:
        best = (thr, acc)
print("mejor umbral CV observado:", best)
print("rango CV Poisson:", gm[gm.familia == "poisson"].cv_obs.agg(["min", "max"]).round(3).to_dict(),
      " rango CV heterogéneas:", gm[gm.familia != "poisson"].cv_obs.agg(["min", "max"]).round(3).to_dict())
print("corr(cv_obs, a_K/D):", np.corrcoef(gm.cv_obs, gm.a_K / gm.D)[0, 1].round(3))
