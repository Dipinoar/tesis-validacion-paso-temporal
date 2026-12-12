"""Rasgos verdaderos de entrevistados y nominados (campaña de nominación)."""
import glob, os
import numpy as np
import pandas as pd

from rutas import NOMINACION as BASE, INTERMEDIOS
pref = ["truth_egos", "truth_nominees", "truth_first_names"]
feat = ["incident_degree", "in_degree", "out_degree", "bridge_in", "bridge_out"]
cols = ["graph_id", "profile_id", "N", "l", "episode", "m_ppm", "M", "interviews", "nominee_count",
        "substitution_unique", "first_name_unique", "restarts", "duplicate_nominations", "ego_nominee_intersection",
        "interviewed_unique_cumulative", "nominee_unique_cumulative"]
for p in pref:
    for f in feat:
        cols += [f"{p}_{f}_sum", f"{p}_{f}_count"]
files = sorted(glob.glob(os.path.join(BASE, "graph_*", "observation_episodes.parquet")))
obs = pd.concat([pd.read_parquet(f, columns=cols) for f in files], ignore_index=True)
print(obs.shape)
obs["familia"] = obs["profile_id"].str.replace(r"_mix\d+", "", regex=True)
for p in pref:
    for f in feat:
        obs[f"{p}:{f}"] = obs[f"{p}_{f}_sum"] / obs[f"{p}_{f}_count"]
obs["ego_nom_overlap_%"] = 100 * obs["ego_nominee_intersection"] / obs["interviews"]
obs["restarts_per_1000_int"] = 1000 * obs["restarts"] / obs["interviews"]
keep = [c for c in obs.columns if ":" in c] + ["ego_nom_overlap_%", "restarts_per_1000_int"]
g = obs.groupby(["familia", "m_ppm"])[keep].mean()
pd.set_option("display.width", 250)
show = ["truth_egos:incident_degree", "truth_nominees:incident_degree", "truth_egos:bridge_in",
        "truth_nominees:bridge_in", "truth_egos:out_degree", "truth_nominees:out_degree",
        "ego_nom_overlap_%", "restarts_per_1000_int"]
print(g[show].round(2).to_string())
obs.to_parquet(INTERMEDIOS / "c3_obs.parquet")
