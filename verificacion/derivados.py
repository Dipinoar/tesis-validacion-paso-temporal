"""Deriva todas las cantidades nuevas que usa la versión revisada de la tesis.

Lee los registros de las tres campañas y las tablas de este repositorio, y escribe CSV en salidas/derivados/.
Requiere haber ejecutado c3_cargar.py, c3_verificar.py y c3_mecanismo.py (intermedios en salidas/intermedios/).
"""
import glob, json, os
import numpy as np
import pandas as pd
from scipy import stats

from rutas import TABLAS as SUP, DERIVADOS as OUT, INTERMEDIOS, EXPLORACION, SATURACION, NOMINACION


def estratificado(g, col, pesos=None):
    """g: medias por grafo con columnas profile_id, N, col. Devuelve estimación, EE y gl."""
    s = g.groupby(["profile_id", "N"])[col].agg(["mean", "var", "count"])
    w = np.full(len(s), 1 / len(s)) if pesos is None else pesos
    v = w ** 2 * s["var"] / s["count"]
    est = float(np.sum(w * s["mean"]))
    se = float(np.sqrt(v.sum()))
    gl = float(v.sum() ** 2 / np.sum(v ** 2 / (s["count"] - 1)))
    return est, se, gl


# ---------------------------------------------------------------- Campaña 1
# Definición de cada escenario, tomada de las tablas scenarios de los 128 fragmentos
e = pd.concat([pd.read_parquet(f, columns=["scenarioId", "scenario_json"])
               for f in sorted(glob.glob(f"{EXPLORACION}/shard-*-of-128/scenarios.parquet"))], ignore_index=True)
assert e.groupby("scenarioId").scenario_json.nunique().max() == 1
e = e.drop_duplicates("scenarioId")
par = []
for sid, sj in zip(e.scenarioId, e.scenario_json):
    j = json.loads(sj)
    dg = j["degrees"]
    par.append(dict(scenario_id=sid, familia_esc=dg["family"], catalogo=j["catalogGroup"], modelo=j["model"],
                    transmision=j["transmissionMode"],
                    od=dg.get("overdispersion") or dg.get("targetOverdispersion") or 0.0,
                    rho_io=dg.get("inOutCorrelation"), d=j["meanDegree"],
                    R=j["epidemiology"].get("reproductionProxy"), i0=j["epidemiology"]["initialInfectedFraction"],
                    bvar=j["bridges"].get("individualVariability")))
par = pd.DataFrame(par)
par.to_csv(f"{OUT}/c1_parametros_escenarios.csv", index=False)

c = pd.read_csv(f"{SUP}/exploracion/cargas_por_condicion.csv")
esc = (c.groupby(["catalogo", "familia", "scenario_id"])
         .agg(d5=("d_5", "mean"), d10=("d_10", "mean"), g5=("grado_5", "mean"), g10=("grado_10", "mean"),
              inv_tamanos=("inversion", "sum"), tamanos=("inversion", "size")).reset_index()
         .merge(par[["scenario_id", "od", "rho_io", "d", "R", "i0", "bvar"]], on="scenario_id", how="left"))
esc["r5"] = 100 * esc.d5 / esc.g5
esc["r10"] = 100 * esc.d10 / esc.g10
esc["patron"] = np.select([(esc.d5 < 0) & (esc.d10 > 0), (esc.d5 > 0) & (esc.d10 > 0), (esc.d5 < 0) & (esc.d10 < 0)],
                          ["inversion", "K_ambas", "D_ambas"], "K5_D10")
esc.to_csv(f"{OUT}/c1_escenarios.csv", index=False)
core = c[c.catalogo == "core"]
res = {}
for col in ["d_5", "d_10"]:
    tot = core[col].var(ddof=0)
    within = core.groupby("scenario_id")[col].var(ddof=0).mean()
    res[f"R2_{col}"] = 1 - within / tot
ec = esc[esc.catalogo == "core"]
res.update(escenarios_core=len(ec), inv_5_tamanos=int((ec.inv_tamanos == 5).sum()),
           inv_4=int((ec.inv_tamanos == 4).sum()), inv_3=int((ec.inv_tamanos == 3).sum()),
           inv_media=int((ec.patron == "inversion").sum()), D_ambas_media=int((ec.patron == "D_ambas").sum()),
           max_min_abs_incompletos=float(ec[ec.inv_tamanos < 5][["d5", "d10"]].abs().min(axis=1).max()))
es = esc[esc.catalogo == "stress"]
res.update(stress_escenarios=len(es), stress_K_ambas=int((es.patron == "K_ambas").sum()),
           stress_inversion=int((es.patron == "inversion").sum()))
q1, q3 = core.d_10.quantile([0.25, 0.75])
res.update(iqr_d10=float(q3 - q1), ancho_ic_sim_10=31.5412996444 - 31.1770696264)
bins = pd.cut(ec.od, [-0.01, 0.001, 0.25, 0.5, 1.0], labels=["0", "(0;0,25]", "(0,25;0,5]", "(0,5;1]"])
tb = ec.groupby(bins, observed=True).agg(escenarios=("r10", "size"), r5=("r5", "mean"), r10=("r10", "mean"))
tb.to_csv(f"{OUT}/c1_sobredispersion_bins.csv")
for p in ["od", "rho_io", "d", "R", "i0", "bvar"]:
    res[f"corr_d10_{p}"] = float(np.corrcoef(ec.d10, ec[p].astype(float))[0, 1])
X = np.column_stack([np.ones(len(ec)), ec.od, ec.d, ec.R, ec.i0, ec.rho_io, ec.bvar])
b, *_ = np.linalg.lstsq(X, ec.r10, rcond=None)
res["R2_meta_r10"] = float(1 - np.sum((ec.r10 - X @ b) ** 2) / np.sum((ec.r10 - ec.r10.mean()) ** 2))
pd.Series(res).to_csv(f"{OUT}/c1_resumen.csv")

# Grado y nominación por modelo, transmisión, catálogo y calendario (capítulo 4), desde los desenlaces crudos:
# media de las dos trayectorias de cada grafo, de los cuatro grafos de cada celda y de las celdas del grupo.
o1 = pd.concat([pd.read_parquet(f, columns=["task_id", "scenario_id", "trajectory_index", "policy", "schedule", "model",
                                            "transmission", "dose_basis_points", "population",
                                            "intercommunity_infections"])
                for f in sorted(glob.glob(f"{EXPLORACION}/shard-*-of-128/outcomes.parquet"))], ignore_index=True)
o1 = o1[o1.policy.isin(["observed_degree", "acquaintance"])].merge(par[["scenario_id", "catalogo"]], on="scenario_id")
o1["Y"] = 1000.0 * o1.intercommunity_infections / o1.population
nivel = ["model", "transmission", "catalogo", "schedule", "dose_basis_points", "policy"]
g1 = (o1.groupby(nivel + ["scenario_id", "population", "task_id"]).Y.mean()
        .groupby(level=nivel + ["scenario_id", "population"]).mean()
        .groupby(level=nivel).mean().unstack("policy").reset_index())
pd.DataFrame(dict(modelo=g1.model, transmision=g1.transmission, catalogo=g1.catalogo,
                  calendario=np.where(g1.schedule.str.startswith("one_shot"), "unica", "renovada"),
                  dosis=g1.dose_basis_points / 100, D=g1.observed_degree, K=g1.acquaintance,
                  D_menos_K=g1.observed_degree - g1.acquaintance,
                  rel=100 * (g1.observed_degree - g1.acquaintance) / g1.observed_degree)
             ).to_csv(f"{OUT}/c1_grupos.csv", index=False)

# Mezcla realizada de los grafos del grupo analizado y de la campaña completa
grp = par[(par.catalogo == "core") & (par.modelo == "SISA") & (par.transmision == "frequency")].scenario_id
nets = pd.concat([pd.read_parquet(f, columns=["scenarioId", "graphArtifactSha256", "realizedMixing", "realizedMeanDegree",
                                              "communityCount"])
                  for f in glob.glob(f"{EXPLORACION}/shard-*/networks.parquet")], ignore_index=True)
nets_g = nets[nets.scenarioId.isin(set(grp))].drop_duplicates("graphArtifactSha256")
nets_all = nets.drop_duplicates("graphArtifactSha256")
nets_g[["realizedMixing"]].to_csv(f"{OUT}/c1_mezcla_grupo.csv", index=False)
pd.Series(dict(grafos_grupo=len(nets_g), grafos_total=len(nets_all),
               med_grupo=nets_g.realizedMixing.median(), q1_grupo=nets_g.realizedMixing.quantile(.25),
               q3_grupo=nets_g.realizedMixing.quantile(.75))).to_csv(f"{OUT}/c1_mezcla_resumen.csv")

# ---------------------------------------------------------------- Campaña 2 (por grafo)
files = sorted(glob.glob(f"{SATURACION}/graph_*/outcomes.parquet"))
d2 = pd.concat([pd.read_parquet(f, columns=["graph_id", "profile_id", "N", "l", "d", "policy", "m_ppm", "q_ppm",
                                             "intercommunity_infections", "first_intercommunity_infection_step"])
                for f in files], ignore_index=True)
res2 = dict(primer_cruce_paso1=float((d2.first_intercommunity_infection_step == 1).mean()))
d2 = d2[(d2.m_ppm == 100000) & d2.policy.isin(["degree_egos", "acquaintance_nominees"])]
d2["Y"] = 1000.0 * d2.intercommunity_infections.astype(float) / d2.N
w2 = d2.pivot_table(index=["graph_id", "profile_id", "N", "l", "d", "q_ppm"], columns="policy", values="Y").reset_index()
w2["DK"] = w2.degree_egos - w2.acquaintance_nominees
g2 = w2.groupby(["graph_id", "profile_id", "N", "q_ppm"]).DK.mean().reset_index()
g2["familia"] = g2.profile_id.str.replace(r"_mix\d+", "", regex=True)
g2.to_csv(f"{OUT}/c2_grafo_DK.csv", index=False)
p = g2.pivot_table(index="graph_id", columns="q_ppm", values="DK")
for mg in [1, 5, 10, 20]:
    res2[f"margen_{mg}"] = int(((p[50000] < -mg) & (p[100000] > mg)).sum())
pd.Series(res2).to_csv(f"{OUT}/c2_resumen.csv")

# ---------------------------------------------------------------- Campaña 3
o3 = pd.read_parquet(INTERMEDIOS / "c3_outcomes.parquet")
w = pd.read_parquet(INTERMEDIOS / "c3_wide.parquet")
res3 = {}
fc = []
for f in sorted(glob.glob(f"{NOMINACION}/graph_*/outcomes.parquet")):
    fc.append(pd.read_parquet(f, columns=["first_intercommunity_infection_step"]))
res3["primer_cruce_paso1"] = float((pd.concat(fc).first_intercommunity_infection_step == 1).mean())

# Medias por familia y por mezcla en todas las celdas, absolutas y relativas
gm = (w.groupby(["familia", "mezcla", "profile_id", "N", "graph_id", "m_ppm", "q_ppm"])
        [["D", "K", "U", "P", "E", "C", "RU", "a_K", "a_U", "eta"]].mean().reset_index())
fam = gm.groupby(["familia", "m_ppm", "q_ppm"])[["D", "K", "U", "P", "E", "C", "RU", "a_K", "a_U", "eta"]].mean().reset_index()
fam["rel_a_K"] = 100 * fam.a_K / fam.D
fam["rel_P_D"] = 100 * (fam.P - fam.D) / fam.P
fam["rel_P_K"] = 100 * (fam.P - fam.K) / fam.P
fam["qm"] = fam.q_ppm / fam.m_ppm
fam.to_csv(f"{OUT}/c3_familia_celdas.csv", index=False)
mez = gm.groupby(["mezcla", "m_ppm", "q_ppm"])[["D", "K", "U", "P", "a_K", "a_U", "eta"]].mean().reset_index()
mez["rel_a_K"] = 100 * mez.a_K / mez.D
mez["rel_P_D"] = 100 * (mez.P - mez.D) / mez.P
mez["rel_P_K"] = 100 * (mez.P - mez.K) / mez.P
mez.to_csv(f"{OUT}/c3_mezcla_celdas.csv", index=False)
cat = gm.groupby(["profile_id", "N", "m_ppm", "q_ppm"])[["D", "K", "U", "P", "a_K"]].mean().groupby(["m_ppm", "q_ppm"]).mean().reset_index()
cat["rel_a_K"] = 100 * cat.a_K / cat.D
cat["qm"] = cat.q_ppm / cat.m_ppm
cat.to_csv(f"{OUT}/c3_catalogo_celdas.csv", index=False)

# Contrastes en volumen total (V) para las celdas clave
o3["V"] = 1000.0 * o3.susceptible_to_infectious.astype(float) / o3.N
code = {"degree_egos": "D", "acquaintance_nominees": "K", "acquaintance_single_name": "U"}
vv = o3[o3.policy.isin(code) & (o3.m_ppm == 100000) & o3.q_ppm.isin([50000, 75000, 100000])].copy()
vv["pol"] = vv.policy.map(code)
vw = vv.pivot_table(index=["graph_id", "profile_id", "N", "l", "d", "q_ppm"], columns="pol", values="V").reset_index()
rows = []
for q, x in vw.groupby("q_ppm"):
    for a, b2 in [("D", "K"), ("D", "U"), ("U", "K")]:
        x = x.copy(); x["c"] = x[a] - x[b2]
        gg = x.groupby(["profile_id", "N", "graph_id"])[["c", "D"]].mean().reset_index()
        est, se, gl = estratificado(gg, "c")
        Dm = estratificado(gg, "D")[0]
        rows.append(dict(q_ppm=q, contraste=f"{a}-{b2}", est=est, ee=se, rel_pct_D=100 * est / Dm, V_D=Dm))
pd.DataFrame(rows).to_csv(f"{OUT}/c3_volumen.csv", index=False)

# Descomposición por ruta en la tercera campaña (D-E, E-C, C-K) a m = 10 %
rows = []
for q in [50000, 60000, 75000, 90000, 95000, 100000]:
    x = w[(w.m_ppm == 100000) & (w.q_ppm == q)]
    gg = x.groupby(["profile_id", "N", "graph_id"])[["ordenD", "conj", "ordenK", "a_K"]].mean().reset_index()
    rows.append(dict(q_ppm=q, **{c2: estratificado(gg, c2)[0] for c2 in ["ordenD", "conj", "ordenK", "a_K"]}))
pd.DataFrame(rows).to_csv(f"{OUT}/c3_ruta.csv", index=False)

# Componentes de varianza anidados en la celda principal
rows = []
x = w[(w.m_ppm == 100000) & (w.q_ppm == 75000)]
for col in ["eta", "a_K"]:
    ol = x.groupby(["profile_id", "N", "graph_id", "l"])[col].agg(["mean", "var"]).reset_index()
    s2e = ol["var"].mean()
    gl_ = ol.groupby(["profile_id", "N", "graph_id"])["mean"].agg(["mean", "var"]).reset_index()
    s2o = max(gl_["var"].mean() - s2e / 2, 0)
    ruido = s2o / 2 + s2e / 4
    vb = gl_.groupby(["profile_id", "N"])["mean"].var().mean()
    tau2 = vb - ruido
    mu = x[col].mean()
    t = np.sqrt(max(tau2, 0))
    pexc = stats.norm.sf((1 - mu) / t) + stats.norm.cdf((-1 - mu) / t) if (col == "eta" and t > 0) else np.nan
    rows.append(dict(contraste=col, sigma2_dinamica=s2e, sigma2_observacion=s2o, ruido_media_grafo=ruido,
                     var_entre_grafos=vb, tau2=tau2, tau=t, fraccion_ruido=ruido / vb, p_exceso=pexc,
                     grafos_esperados=960 * pexc if pexc == pexc else np.nan))
pd.DataFrame(rows).to_csv(f"{OUT}/c3_varianza.csv", index=False)

# Regla observable: CV del grado observado entre entrevistados (m = 10 %)
obsf = sorted(glob.glob(f"{NOMINACION}/graph_*/observation_episodes.parquet"))
ob = pd.concat([pd.read_parquet(f, columns=["graph_id", "m_ppm", "ego_score_count", "ego_score_sum", "ego_score_sum_sq"])
                for f in obsf], ignore_index=True)
ob = ob[ob.m_ppm == 100000]
mu_ = ob.ego_score_sum / ob.ego_score_count
ob["cv"] = np.sqrt(ob.ego_score_sum_sq / ob.ego_score_count - mu_ ** 2) / mu_
cvg = ob.groupby("graph_id").cv.mean().reset_index()
xm = (x.groupby(["graph_id", "familia"])[["a_K", "D"]].mean().reset_index().merge(cvg, on="graph_id"))
xm["rel"] = 100 * xm.a_K / xm.D
xm.to_csv(f"{OUT}/c3_cv_observado.csv", index=False)
res3["corr_cv_rel"] = float(np.corrcoef(xm.cv, xm.rel)[0, 1])
res3["acierto_umbral_0.4"] = float(np.mean(np.where(xm.cv > 0.4, 1, -1) == np.sign(xm.a_K)))
for f_, gx in xm.groupby("familia"):
    res3[f"cv_min_{f_}"] = gx.cv.min(); res3[f"cv_max_{f_}"] = gx.cv.max()

# Grado y puentes verdaderos de entrevistados y nominados
obs = pd.read_parquet(INTERMEDIOS / "c3_obs.parquet")
cols = ["truth_egos:incident_degree", "truth_nominees:incident_degree", "truth_egos:bridge_in",
        "truth_nominees:bridge_in", "truth_egos:bridge_out", "truth_nominees:bridge_out", "ego_nom_overlap_%"]
obs.groupby(["familia", "m_ppm"])[cols].mean().reset_index().to_csv(f"{OUT}/c3_grado_entrevistados_nominados.csv", index=False)

# Cobertura aleatoria equivalente (m = 10 %)
pol = pd.read_csv(f"{SUP}/nominacion/tablas/politicas_por_celda.csv")
P = pol.drop_duplicates("q_ppm")[["q_ppm", "P"]].sort_values("q_ppm")
xq = pol[pol.m_ppm == 100000][["q_ppm", "D", "K", "U", "P"]].copy()
for pc in ["D", "K"]:
    xq[f"eq_{pc}"] = [np.interp(-y, -P.P.values, P.q_ppm.values / 1e4) if y >= P.P.min() else np.nan for y in xq[pc]]
xq.to_csv(f"{OUT}/c3_cobertura_equivalente.csv", index=False)
P.to_csv(f"{OUT}/c3_sorteo_por_q.csv", index=False)

# Hitos: contrastes acumulados con intervalos puntuales (m = 10 %)
lmf = sorted(glob.glob(f"{NOMINACION}/graph_*/landmarks.parquet"))
parts = []
for f in lmf:
    t_ = pd.read_parquet(f, columns=["graph_id", "profile_id", "N", "l", "d", "policy", "m_ppm", "q_ppm",
                                     "landmark_index", "time", "intercommunity_infections"])
    t_ = t_[(t_.m_ppm == 100000) & t_.q_ppm.isin([50000, 75000, 100000]) & t_.policy.isin(code)]
    parts.append(t_)
lm = pd.concat(parts, ignore_index=True)
lm["Y"] = 1000.0 * lm.intercommunity_infections.astype(float) / lm.N
lm["pol"] = lm.policy.map(code)
lw = lm.pivot_table(index=["graph_id", "profile_id", "N", "l", "d", "q_ppm", "landmark_index", "time"],
                    columns="pol", values="Y").reset_index()
rows = []
for (q, li, tm), xx in lw.groupby(["q_ppm", "landmark_index", "time"]):
    for a, b2 in [("U", "K"), ("D", "K"), ("D", "U")]:
        xx = xx.copy(); xx["c"] = xx[a] - xx[b2]
        gg = xx.groupby(["profile_id", "N", "graph_id"]).c.mean().reset_index()
        est, se, gl = estratificado(gg, "c")
        tq = stats.t.ppf(0.975, gl) if gl > 1 else np.nan
        rows.append(dict(q_ppm=q, hito=li, tiempo=tm, contraste=f"{a}-{b2}", est=est, li=est - tq * se, ls=est + tq * se))
pd.DataFrame(rows).to_csv(f"{OUT}/c3_hitos.csv", index=False)
pd.Series(res3).to_csv(f"{OUT}/c3_resumen.csv")

# ---------------------------------------------------------------- Refinamiento
d = pd.read_csv(f"{SUP}/refinamiento/tablas/desenlaces_pareados.csv")
d["Y"] = 1000.0 * d.intercommunity_infections / d.N
d["pol"] = d.policy.map({"degree_egos": "D", "acquaintance_nominees": "K", "acquaintance_single_name": "U", "population_random": "P"})
rw = d.pivot_table(index=["graph_id", "profile_id", "N", "l", "d", "time_step", "q_ppm"], columns="pol", values="Y").reset_index()
rows = []
for q in [50000, 75000, 100000]:
    for p_ in ["D", "K", "U", "P"]:
        vals = []
        for dt in [0.025, 0.0125, 0.00625]:
            xx = rw[(rw.time_step == dt) & (rw.q_ppm == q)].dropna(subset=[p_])
            if len(xx):
                gg = xx.groupby(["profile_id", "N", "graph_id"])[p_].mean().reset_index()
                vals.append(estratificado(gg, p_)[0])
        if len(vals) == 3:
            rows.append(dict(q_ppm=q, politica=p_, h025=vals[0], h0125=vals[1], h00625=vals[2],
                             cambio_rel_pct=100 * (vals[0] - vals[2]) / vals[2]))
pd.DataFrame(rows).to_csv(f"{OUT}/r4_niveles.csv", index=False)
rows = []
for q, a, b2 in [(50000, "D", "K"), (50000, "D", "U"), (75000, "U", "K"), (75000, "P", "D"), (75000, "P", "K"),
                 (75000, "P", "U"), (100000, "D", "K"), (100000, "D", "U")]:
    ests = []
    for dt in [0.0125, 0.00625]:
        xx = rw[(rw.time_step == dt) & (rw.q_ppm == q)].copy(); xx["c"] = xx[a] - xx[b2]
        gg = xx.groupby(["profile_id", "N", "graph_id"]).c.mean().reset_index()
        ests.append(estratificado(gg, "c")[0])
    rows.append(dict(q_ppm=q, contraste=f"{a}-{b2}", richardson=2 * ests[1] - ests[0]))
pd.DataFrame(rows).to_csv(f"{OUT}/r4_richardson.csv", index=False)
print("listo")
for fn in ["c1_resumen", "c2_resumen", "c3_resumen"]:
    print(pd.read_csv(f"{OUT}/{fn}.csv", index_col=0).to_string())
