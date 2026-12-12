"""Cuenta de primer orden del cambio de orden entre grado y nominación (secciones 4.7 y 6.4).

1. Primera campaña, grupo analizado: grado verdadero medio y proporción de puentes de los protegidos por cobertura,
   y si la regla con protegidos de mayor grado es la de menor carga.
2. Tercera campaña: proporción de vecinos en otras comunidades de entrevistados y nominados (m = 10 %).
3. Tercera campaña: cociente q/m previsto para el cambio de orden, g_D(q/m) = g_K, con el grado de los
   entrevistados aproximado por una gamma de igual media y varianza, frente al intervalo observado.
Requiere derivados.py (c1_grupos.csv y c3_familia_celdas.csv). Escribe tres CSV en salidas/derivados/.
"""
import glob
import json

import numpy as np
import pandas as pd
import pyarrow.parquet as pq
from scipy import optimize, stats

from rutas import DERIVADOS, EXPLORACION, NOMINACION

# ---------------------------------------------------------------- 1. Primera campaña
cols = ["task_id", "scenario_id", "trajectory_index", "policy", "schedule", "model", "transmission",
        "dose_basis_points", "population", "intercommunity_infections",
        "selected_mean_total_degree", "selected_mean_bridge_degree"]
partes = []
for f in sorted(glob.glob(f"{EXPLORACION}/shard-*-of-128/outcomes.parquet")):
    o = pq.read_table(f, columns=cols).to_pandas()
    partes.append(o[(o.model == "SISA") & (o.transmission == "frequency")
                    & o.schedule.str.startswith("renew") & (o.policy != "none")])
o1 = pd.concat(partes, ignore_index=True)
esc = pd.concat([pq.read_table(f, columns=["scenarioId", "scenario_json"]).to_pandas()
                 for f in sorted(glob.glob(f"{EXPLORACION}/shard-*-of-128/scenarios.parquet"))]).drop_duplicates("scenarioId")
catalogo = {r.scenarioId: json.loads(r.scenario_json)["catalogGroup"] for r in esc.itertuples()}
o1 = o1[o1.scenario_id.map(catalogo) == "core"].copy()
o1["razon_puentes"] = o1.selected_mean_bridge_degree / o1.selected_mean_total_degree
c1 = (o1.groupby(["dose_basis_points", "policy"])
        .agg(grado_protegido=("selected_mean_total_degree", "mean"), razon_puentes=("razon_puentes", "mean"))
        .unstack("policy"))
c1.columns = [f"{a}_{b}" for a, b in c1.columns]
c1 = c1.reset_index().rename(columns={"dose_basis_points": "dosis_pb"})
g = pd.read_csv(f"{DERIVADOS}/c1_grupos.csv")
g = g[(g.modelo == "SISA") & (g.transmision == "frequency") & (g.catalogo == "core") & (g.calendario == "renovada")]
c1 = c1.merge(g[["dosis", "D_menos_K"]].assign(dosis_pb=lambda x: (100 * x.dosis).round().astype(int)), on="dosis_pb")
c1["coincide"] = np.sign(c1.D_menos_K) == np.sign(c1.grado_protegido_acquaintance - c1.grado_protegido_observed_degree)
# Carga de las tres reglas: media de las trayectorias de cada grafo, de los grafos de cada condición y de las condiciones
o1["Y"] = 1000.0 * o1.intercommunity_infections / o1.population
carga = (o1.groupby(["dose_basis_points", "policy", "scenario_id", "population", "task_id"]).Y.mean()
           .groupby(level=["dose_basis_points", "policy", "scenario_id", "population"]).mean()
           .groupby(level=["dose_basis_points", "policy"]).mean().unstack("policy"))
grado = c1.set_index("dosis_pb")[[f"grado_protegido_{p}" for p in carga.columns]]
grado.columns = carga.columns
c1["orden_tres_reglas"] = [list(carga.loc[d].sort_values().index) == list(grado.loc[d].sort_values(ascending=False).index)
                           for d in c1.dosis_pb]
c1 = c1.merge(carga.add_prefix("carga_").reset_index().rename(columns={"dose_basis_points": "dosis_pb"}), on="dosis_pb")
c1.to_csv(f"{DERIVADOS}/cuenta_primer_orden_c1.csv", index=False)
r = c1[[c for c in c1.columns if c.startswith("razon_puentes")]]
print("1. Primera campaña, grupo analizado con renovación")
print(c1[["dosis", "grado_protegido_observed_degree", "grado_protegido_acquaintance", "grado_protegido_random",
          "D_menos_K", "coincide", "orden_tres_reglas"]].round(2).to_string(index=False))
print(f"   proporción de puentes de los protegidos: entre {r.min().min():.4f} y {r.max().max():.4f};",
      f"signo coincidente en {int(c1.coincide.sum())} de {len(c1)} coberturas;",
      f"tres reglas ordenadas por el grado de sus protegidos en {int(c1.orden_tres_reglas.sum())}")

# ---------------------------------------------------------------- 2 y 3. Tercera campaña
pref = ["truth_egos", "truth_nominees"]
cols = ["profile_id", "m_ppm"] + [f"{p}_{v}_{s}" for p in pref for v in ("incident_degree", "bridge_in", "bridge_out")
                                  for s in ("sum", "count")] + ["truth_egos_incident_degree_sum_sq"]
e = pd.concat([pq.read_table(f, columns=cols).to_pandas()
               for f in sorted(glob.glob(f"{NOMINACION}/graph_*/observation_episodes.parquet"))], ignore_index=True)
e["familia"] = e.profile_id.str.replace(r"_mix\d+", "", regex=True)
e["mezcla"] = e.profile_id.str.extract(r"mix(\d+)").astype(int)[0] / 100

filas = []
for (fam, mz), x in e[e.m_ppm == 100000].groupby(["familia", "mezcla"]):
    fila = dict(familia=fam, mu=mz)
    for p, nombre in zip(pref, ("entrevistados", "nominados")):
        fila[nombre] = ((x[f"{p}_bridge_in_sum"].sum() + x[f"{p}_bridge_out_sum"].sum())
                        / x[f"{p}_incident_degree_sum"].sum())
    filas.append(fila)
pu = pd.DataFrame(filas)
pu.to_csv(f"{DERIVADOS}/puentes_c3.csv", index=False)
print("\n2. Tercera campaña, proporción de vecinos en otras comunidades (m = 10 %)")
print(pu.round(4).to_string(index=False))


def g_D(media, var, f):
    """Grado medio del cuantil superior f de una gamma con la media y la varianza dadas."""
    forma, escala = media ** 2 / var, var / media
    corte = stats.gamma.ppf(1 - f, forma, scale=escala)
    return media * stats.gamma.sf(corte, forma + 1, scale=escala) / f


fam_obs = pd.read_csv(f"{DERIVADOS}/c3_familia_celdas.csv")
fam_obs["qm"] = fam_obs.q_ppm / fam_obs.m_ppm
filas = []
for (m, fam), x in e.groupby(["m_ppm", "familia"]):
    n = x.truth_egos_incident_degree_count.sum()
    media = x.truth_egos_incident_degree_sum.sum() / n
    var = x.truth_egos_incident_degree_sum_sq.sum() / n - media ** 2
    g_K = x.truth_nominees_incident_degree_sum.sum() / x.truth_nominees_incident_degree_count.sum()
    prevista = optimize.brentq(lambda f: g_D(media, var, f) - g_K, 1e-3, 1 - 1e-9)
    obs = fam_obs[(fam_obs.m_ppm == m) & (fam_obs.familia == fam)].sort_values("qm")
    negativos, positivos = obs[obs.a_K < 0], obs[obs.a_K > 0]
    unico = positivos.empty or negativos.empty or negativos.qm.max() < positivos.qm.min()
    li = negativos.qm.max() if not positivos.empty else np.nan
    ls = positivos.qm.min() if not positivos.empty else np.nan
    filas.append(dict(m_pct=m / 1e4, familia=fam, media_entrevistados=media, de_entrevistados=np.sqrt(var),
                      grado_nominados=g_K, qm_prevista=prevista, qm_obs_inferior=li, qm_obs_superior=ls,
                      cruce_unico=unico, dentro=(li < prevista <= ls) if ls == ls else prevista > obs.qm.max()))
cu = pd.DataFrame(filas)
cu.to_csv(f"{DERIVADOS}/cuenta_primer_orden_c3.csv", index=False)
print("\n3. Tercera campaña, q/m previsto y observado para el cambio de orden")
print(cu.round(3).to_string(index=False))
con = cu[cu.qm_obs_superior.notna()]
exceso = (con.qm_prevista - con.qm_obs_superior).clip(lower=0)
print(f"   con cruce en la grilla: {len(con)}; previsto dentro del intervalo: {int(con.dentro.sum())};",
      f"exceso máximo sobre el límite superior: {exceso.max():.3f}; previsto por debajo del límite inferior:",
      int((con.qm_prevista <= con.qm_obs_inferior).sum()))
