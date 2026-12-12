"""Figuras de la versión revisada de la tesis con un estilo único.

Estilo: Arial (compatible con la Helvetica del texto), coma decimal, espacio fino para miles, sin títulos
incrustados, paleta fija por política y salida vectorial en PDF. Lee las tablas de este repositorio y los derivados de
salidas/derivados (ver derivados.py).
"""
import json
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter, FixedLocator
from matplotlib.lines import Line2D
from matplotlib.patches import Patch

from rutas import TABLAS as SUP, DERIVADOS as DER, FIGURAS as OUT, VISTAS
NOM = SUP / "nominacion" / "tablas"
SAT = SUP / "saturacion" / "tablas"

plt.rcParams.update({
    "font.family": "Arial", "font.size": 8, "axes.labelsize": 8, "xtick.labelsize": 7.5, "ytick.labelsize": 7.5,
    "legend.fontsize": 7, "axes.spines.top": False, "axes.spines.right": False, "axes.linewidth": 0.7,
    "xtick.major.width": 0.7, "ytick.major.width": 0.7, "pdf.fonttype": 42, "ps.fonttype": 42,
    "mathtext.fontset": "custom", "mathtext.rm": "Arial", "mathtext.it": "Arial:italic", "mathtext.bf": "Arial:bold",
    "axes.grid": True, "grid.color": "0.9", "grid.linewidth": 0.6, "axes.axisbelow": True,
    "legend.frameon": False, "figure.dpi": 150, "savefig.bbox": "tight", "savefig.pad_inches": 0.03,
})
THIN = "\u2009"


def num(v, dec=None):
    """Formato español: coma decimal y espacio fino para miles (solo desde 10 000)."""
    if dec is None:
        s = f"{v:g}"
    else:
        s = f"{v:.{dec}f}"
    neg = s.startswith("-")
    s = s.lstrip("-")
    ent, _, frac = s.partition(".")
    if len(ent) > 4:
        ent = f"{int(ent):,}".replace(",", THIN)
    s = ent + ("," + frac if frac else "")
    return ("−" if neg else "") + s


FMT = FuncFormatter(lambda v, _: num(round(v, 6)))
POL = {"D": "#0072B2", "K": "#009E73", "U": "#D55E00", "P": "#8C8C8C", "E": "#56B4E9", "C": "#7FCDBB",
       "0": "#222222"}
POL_N = {"D": "Grado observado", "K": "Nominación con sustitución", "U": "Nominación de primera mención",
         "P": "Sorteo poblacional", "E": "Sorteo entre entrevistados", "C": "Sorteo entre nominados",
         "0": "Sin protección"}
FAM = ["poisson", "gamma_poisson", "lognormal_poisson"]
FAM_N = {"poisson": "Poisson", "gamma_poisson": "Gamma–Poisson", "lognormal_poisson": "Lognormal–Poisson"}
FAM_C = {"poisson": "#4D4D4D", "gamma_poisson": "#E69F00", "lognormal_poisson": "#CC79A7"}
FAM_M = {"poisson": "o", "gamma_poisson": "s", "lognormal_poisson": "^"}


def panel(ax, letra):
    ax.text(-0.12, 1.04, letra, transform=ax.transAxes, fontsize=9.5, fontweight="bold", va="bottom", ha="left")


def guardar(fig, nombre):
    fig.savefig(f"{OUT}/{nombre}.pdf")
    fig.savefig(f"{VISTAS}/vista_{nombre}.png", dpi=110)
    plt.close(fig)


# ====================================================================== Campaña 1
# C1-a. Composición (apéndice)
dist = pd.read_csv(f"{SUP}/exploracion/distribucion_por_calendario.csv")
grupos = [("SISA", "none", "SISA · sin protección"), ("SISA", "one_shot_infectious_timescale", "SISA · aplicación única"),
          ("SISA", "renew_each_infectious_timescale", "SISA · renovación"), ("SIRA", "none", "SIRA · sin protección"),
          ("SIRA", "one_shot_infectious_timescale", "SIRA · aplicación única")]
etq = ["0–50", "50–100", "100–250", "250–500", "500–\n1000", "1000–\n2000", "≥ 2000"]
fig, axs = plt.subplots(1, 2, figsize=(6.5, 2.4), gridspec_kw=dict(width_ratios=[1, 2.3]))
tot = [dist[(dist.modelo == m) & (dist.calendario == c)].desenlaces.sum() for m, c, _ in grupos]
y = np.arange(len(grupos))[::-1]
axs[0].barh(y, np.array(tot) / 1000, color=["#222222", "#56B4E9", "#0072B2", "#222222", "#56B4E9"], height=0.6)
for yi, t in zip(y, tot):
    if t > 50000:
        axs[0].text(t / 1000 - 4, yi, num(t), va="center", ha="right", fontsize=7.5, color="white")
    else:
        axs[0].text(t / 1000 + 4, yi, num(t), va="center", fontsize=7.5)
axs[0].set_yticks(y, [g[2] for g in grupos]); axs[0].set_xlabel("Desenlaces (miles)")
axs[0].set_xlim(0, 270); axs[0].grid(axis="y", visible=False); axs[0].xaxis.set_major_formatter(FMT)
panel(axs[0], "A")
mat = np.array([dist[(dist.modelo == m) & (dist.calendario == c)].porcentaje_en_grupo.values for m, c, _ in grupos])
im = axs[1].imshow(mat, cmap="Blues", vmin=0, vmax=40, aspect="auto")
for i in range(mat.shape[0]):
    for j in range(mat.shape[1]):
        axs[1].text(j, i, num(mat[i, j], 1), ha="center", va="center", fontsize=7.5,
                    color="white" if mat[i, j] > 25 else "black")
axs[1].set_xticks(range(len(etq)), etq, rotation=0, fontsize=6.8); axs[1].set_yticks(range(len(grupos)), [""] * len(grupos))
axs[1].set_xlabel("Transmisiones entre comunidades por mil nodos (intervalo de carga)"); axs[1].grid(False)
for s in axs[1].spines.values():
    s.set_visible(False)
panel(axs[1], "B")
guardar(fig, "c1_composicion")

# C1-b. Mezcla realizada y diferencias pareadas por escenario
mez = pd.read_csv(f"{DER}/c1_mezcla_grupo.csv")
esc = pd.read_csv(f"{DER}/c1_escenarios.csv")
core = esc[esc.catalogo == "core"]
fig, axs = plt.subplots(1, 2, figsize=(6.5, 2.6))
ax = axs[0]
ax.hist(100 * mez.realizedMixing, bins=np.arange(0, 42, 2.5), color="#9ECAE1", edgecolor="white")
med = 100 * mez.realizedMixing.median()
ax.axvline(med, color="#222222", lw=1, ls="--"); ax.text(med + 0.6, ax.get_ylim()[1] * 0.92, f"mediana {num(med, 2)} %", fontsize=7.5)
ax.set_xlabel("Aristas entre comunidades (%)"); ax.set_ylabel("Grafos"); ax.xaxis.set_major_formatter(FMT)
panel(ax, "A")
ax = axs[1]
rng = np.random.default_rng(3)
for k_, (col, xb) in enumerate([("d5", 0), ("d10", 1)]):
    for j, f in enumerate(FAM):
        v = core[core.familia == f][col].values
        x0 = xb * 4 + j
        ax.boxplot(v, positions=[x0], widths=0.55, showfliers=False, patch_artist=True,
                   boxprops=dict(facecolor="white", edgecolor=FAM_C[f]), medianprops=dict(color=FAM_C[f], lw=1.4),
                   whiskerprops=dict(color=FAM_C[f]), capprops=dict(color=FAM_C[f]))
        ax.scatter(x0 + rng.uniform(-0.18, 0.18, len(v)), v, s=7, color=FAM_C[f], alpha=0.7, marker=FAM_M[f], lw=0)
ax.axhline(0, color="0.3", lw=0.8)
ax.set_xticks([1, 5], ["Protección al 5 %", "Protección al 10 %"]); ax.grid(axis="x", visible=False)
ax.set_ylabel("Grado − nominación (cruces por mil nodos)"); ax.yaxis.set_major_formatter(FMT)
ax.legend(handles=[Line2D([], [], marker=FAM_M[f], color=FAM_C[f], ls="", label=FAM_N[f]) for f in FAM], loc="upper left")
panel(ax, "B")
guardar(fig, "c1_mezcla_y_diferencias")

# C1-c. Controles: distribución acumulada por grupo
ctl = pd.read_csv(f"{SUP}/exploracion/controles_por_condicion.csv")
fig, axs = plt.subplots(2, 2, figsize=(6.5, 4.2), sharey=True)
for i, mod in enumerate(["SISA", "SIRA"]):
    for j, cat in enumerate(["core", "stress"]):
        ax = axs[i, j]
        for tm, ls, mk in [("frequency", "-", "o"), ("density", "--", "D")]:
            v = np.sort(ctl[(ctl.modelo == mod) & (ctl.catalogo == cat) & (ctl.transmision == tm)].carga.values)
            p = 100 * np.arange(1, len(v) + 1) / len(v)
            ax.step(v, p, where="post", ls=ls, color="#0072B2" if tm == "frequency" else "#009E73",
                    label="Frecuencia" if tm == "frequency" else "Densidad")
            mdn = np.median(v)
            ax.plot(mdn, 50, marker=mk, color="#0072B2" if tm == "frequency" else "#009E73", mfc="white", ms=5)
        ax.set_xlim(0, 4000 if mod == "SISA" else 400)
        ax.xaxis.set_major_formatter(FMT); ax.set_ylim(0, 101)
        ax.text(0.97, 0.06, f"{mod} · {'central' if cat == 'core' else 'estrés'} ({len(v)} condiciones)", transform=ax.transAxes, fontsize=7.5, ha="right")
        if j == 0:
            ax.set_ylabel("Condiciones acumuladas (%)")
        if i == 1:
            ax.set_xlabel("Transmisiones entre comunidades por mil nodos")
axs[0, 1].legend(loc="center right")
guardar(fig, "c1_control_ecdf")

# C1-d. Diferencia según la cobertura y por escenario
cd = pd.read_csv(f"{SUP}/exploracion/carga_por_dosis.csv")
fig, axs = plt.subplots(1, 2, figsize=(6.5, 2.7))
ax = axs[0]
xs = np.arange(len(cd))
ax.errorbar(xs, cd.grado_menos_nominacion, yerr=[cd.grado_menos_nominacion - cd.inferior_simultaneo_95,
            cd.superior_simultaneo_95 - cd.grado_menos_nominacion], fmt="o", color="#0072B2", ms=4.5, capsize=2)
ax.axhline(0, color="0.3", lw=0.8)
ax.set_xticks(xs, [num(v) for v in cd.dosis_pct]); ax.set_xlabel("Cobertura de protección (%)")
ax.set_ylabel("Grado − nominación (cruces por mil nodos)"); ax.yaxis.set_major_formatter(FMT)
for xi, v in zip(xs, cd.grado_menos_nominacion):
    if abs(v) > 20:
        ax.text(xi + 0.15, v, num(v, 2), fontsize=7.5, va="center")
panel(ax, "A")
ax = axs[1]
for f in FAM:
    x = core[core.familia == f]
    ax.scatter(x.d5, x.d10, s=16, marker=FAM_M[f], color=FAM_C[f], label=FAM_N[f], alpha=0.85, lw=0)
ax.axhline(0, color="0.3", lw=0.8); ax.axvline(0, color="0.3", lw=0.8)
ax.set_xlabel("Grado − nominación al 5 %"); ax.set_ylabel("Grado − nominación al 10 %")
ax.xaxis.set_major_formatter(FMT); ax.yaxis.set_major_formatter(FMT); ax.legend(loc="upper left")
panel(ax, "B")
guardar(fig, "c1_cobertura_y_escenarios")

# C1-e. Ventaja relativa según la sobredispersión
fig, axs = plt.subplots(1, 2, figsize=(6.5, 2.7))
for ax, col, letra, tit in [(axs[0], "r5", "A", "Protección al 5 %"), (axs[1], "r10", "B", "Protección al 10 %")]:
    for f in FAM:
        x = core[core.familia == f]
        ax.scatter(x.od, x[col], s=16, marker=FAM_M[f], color=FAM_C[f], label=FAM_N[f], alpha=0.85, lw=0)
    st = esc[esc.catalogo == "stress"]
    ax.scatter(st.od + rng.uniform(-0.03, 0.03, len(st)), st[col], s=16, marker="D", facecolor="none",
               edgecolor="#542788", label="Estrés (ley de potencia temperada)")
    ax.axhline(0, color="0.3", lw=0.8)
    ax.set_xlabel("Sobredispersión de la propensión al grado"); ax.xaxis.set_major_formatter(FMT); ax.yaxis.set_major_formatter(FMT)
    ax.text(0.5, 1.04, tit, transform=ax.transAxes, ha="center", fontsize=8.5)
    panel(ax, letra)
axs[0].set_ylabel("Grado − nominación\n(% de la carga con grado)")
h_, l_ = axs[1].get_legend_handles_labels()
fig.legend(h_, l_, loc="upper center", ncol=2, bbox_to_anchor=(0.5, -0.01), fontsize=7)
guardar(fig, "c1_sobredispersion")

# ====================================================================== Campaña 2
fam2 = pd.read_csv(f"{SAT}/distribucion_por_familia.csv")
qs2 = [5.0, 6.0, 7.5, 9.0, 9.5, 10.0]
fig, axs = plt.subplots(1, 2, figsize=(6.5, 2.6), gridspec_kw=dict(width_ratios=[1.2, 1], wspace=0.55))
ax = axs[0]
for j, f in enumerate(FAM):
    x = fam2[fam2.familia == f].set_index("q_porcentaje").loc[qs2]
    xp = np.arange(len(qs2)) + (j - 1) * 0.22
    ax.errorbar(xp, x.media, yerr=[x.media - x.p10, x.p90 - x.media], fmt=FAM_M[f], color=FAM_C[f], ms=4.5, capsize=2,
                label=FAM_N[f])
ax.axhline(0, color="0.3", lw=0.8); ax.set_xticks(range(len(qs2)), [num(q) for q in qs2])
ax.set_xlabel("Cobertura de protección (%)"); ax.set_ylabel("Grado − nominación (cruces por mil nodos)")
ax.yaxis.set_major_formatter(FMT); ax.legend(loc="upper left"); ax.grid(axis="x", visible=False)
panel(ax, "A")
ax = axs[1]
mat = np.array([fam2[fam2.familia == f].set_index("q_porcentaje").loc[qs2].favorecen_conocidos.values for f in FAM])
ax.imshow(mat, cmap="Greens", vmin=-60, vmax=420, aspect="auto")
ax.set_xticks(np.arange(-0.5, len(qs2), 1), minor=True); ax.set_yticks(np.arange(-0.5, 3, 1), minor=True)
ax.grid(which="minor", color="white", lw=2); ax.tick_params(which="minor", length=0); ax.tick_params(axis="y", pad=10)
for i in range(3):
    for j in range(len(qs2)):
        ax.text(j, i, str(int(mat[i, j])), ha="center", va="center", fontsize=8, color="white" if mat[i, j] > 250 else "black")
ax.set_xticks(range(len(qs2)), [num(q) for q in qs2]); ax.set_yticks(range(3), [FAM_N[f] for f in FAM])
ax.set_xlabel("Cobertura de protección (%)"); ax.grid(which="major", visible=False)
for s in ax.spines.values():
    s.set_visible(False)
panel(ax, "B")
guardar(fig, "c2_familias")

g2 = pd.read_csv(f"{DER}/c2_grafo_DK.csv")
fig, axs = plt.subplots(1, 4, figsize=(6.5, 2.3), gridspec_kw=dict(width_ratios=[1, 1, 1, 1.05]))
for ax, q, letra in [(axs[0], 50000, "A"), (axs[1], 75000, "B"), (axs[2], 100000, "C")]:
    for f in FAM:
        v = np.sort(g2[(g2.q_ppm == q) & (g2.familia == f)].DK.values)
        ax.step(v, 100 * np.arange(1, len(v) + 1) / len(v), where="post", color=FAM_C[f], label=FAM_N[f])
    ax.axvline(0, color="0.3", lw=0.8)
    ax.set_xlabel("Grado − nominación"); ax.xaxis.set_major_formatter(FMT)
    ax.text(0.5, 1.04, f"q = {num(q / 1e4)} %", transform=ax.transAxes, ha="center", fontsize=8.5)
    panel(ax, letra)
axs[0].set_ylabel("Grafos acumulados (%)")
h_, l_ = axs[0].get_legend_handles_labels()
fig.legend(h_, l_, loc="upper center", ncol=3, bbox_to_anchor=(0.4, -0.02), fontsize=7)
ax = axs[3]
r2 = pd.read_csv(f"{DER}/c2_resumen.csv", index_col=0).iloc[:, 0]
mg = [1, 5, 10, 20]
vals = [int(r2[f"margen_{m}"]) for m in mg]
ax.barh(range(4)[::-1], vals, color="#0072B2", height=0.55)
for yi, v in zip(range(4)[::-1], vals):
    ax.text(v - 15, yi, str(v), ha="right", va="center", color="white", fontsize=8)
ax.set_yticks(range(4)[::-1], [f"> {m}" for m in mg]); ax.set_xlim(0, 960)
ax.set_xlabel("Grafos con inversión"); ax.set_ylabel("Margen (cruces por mil)"); ax.grid(axis="y", visible=False)
panel(ax, "D")
guardar(fig, "c2_distribucion_por_grafo")

ruta = pd.read_csv(f"{SAT}/descomposicion_pareada.csv")
ruta3 = pd.read_csv(f"{DER}/c3_ruta.csv")
fig, ax = plt.subplots(figsize=(6.0, 2.9))
yy = np.arange(len(ruta))[::-1]
left_neg = ruta.orden_entrevistados.values
ax.barh(yy, left_neg, color=POL["D"], height=0.6, label="Orden por grado (D − E)")
ax.barh(yy, ruta.marco_y_relleno, color=POL["K"], height=0.6, label="Conjunto y relleno (E − C)")
ax.barh(yy, ruta.orden_nominados, left=ruta.marco_y_relleno, color="#E69F00", height=0.6, label="Orden de nominación (C − K)")
ax.scatter(ruta.contraste, yy, marker="D", color="black", s=22, zorder=3, label="Total, segunda campaña (D − K)")
ax.scatter(ruta3.a_K.values, yy, marker="x", color="#D55E00", s=26, zorder=4, label="Total, tercera campaña")
ax.axvline(0, color="0.3", lw=0.8)
ax.set_yticks(yy, [f"{num(q)} %" for q in ruta.q_porcentaje]); ax.set_ylabel("Cobertura de protección")
ax.set_xlabel("Contribución a grado − nominación (cruces por mil nodos)"); ax.xaxis.set_major_formatter(FMT)
ax.grid(axis="y", visible=False)
ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.22), ncol=2, fontsize=7)
guardar(fig, "c2_ruta")

# ====================================================================== Campaña 3
iv = pd.read_csv(f"{NOM}/intervalos_123.csv")
NOMC = {"eta": "Primera mención −\nsustitución (η)", "a_K": "Grado −\nsustitución (Δ$_K$)", "a_U": "Grado −\nprimera mención (Δ$_U$)"}
fig, axs = plt.subplots(1, 2, figsize=(6.5, 2.6), gridspec_kw=dict(width_ratios=[1, 1.35]))
ax = axs[0]
pc = iv[(iv.m_ppm == 100000) & (iv.q_ppm == 75000)].set_index("contraste").loc[["eta", "a_K", "a_U"]]
ax.axvspan(-1, 1, color="0.9", zorder=0)
for i, (c, r) in enumerate(pc.iterrows()):
    col = {"eta": POL["U"], "a_K": POL["K"], "a_U": POL["U"]}[c]
    ax.errorbar(r.estimacion, 2 - i, xerr=[[r.estimacion - r.li], [r.ls - r.estimacion]], fmt="o", color="black" if c == "eta" else col,
                capsize=3, ms=4.5)
    ax.text(6.6, 2 - i, f"{num(r.estimacion, 2)}\n[{num(r.li, 2)}; {num(r.ls, 2)}]", va="center", fontsize=6.5)
ax.set_yticks([2, 1, 0], [NOMC[c] for c in ["eta", "a_K", "a_U"]]); ax.set_xlim(-1.5, 11)
ax.set_xlabel("Diferencia (cruces por mil nodos)"); ax.xaxis.set_major_formatter(FMT); ax.grid(axis="y", visible=False)
panel(ax, "A")
ax = axs[1]
x10 = iv[iv.m_ppm == 100000]
for c, mk, dx in [("a_K", "o", -0.12), ("a_U", "s", 0.12)]:
    x = x10[x10.contraste == c].sort_values("q_ppm")
    ax.errorbar(x.q_ppm / 1e4 + dx, x.estimacion, yerr=[x.estimacion - x.li, x.ls - x.estimacion], fmt=mk,
                color=POL["K"] if c == "a_K" else POL["U"], ms=4.2, capsize=2, label=NOMC[c])
ax.axhline(0, color="0.3", lw=0.8); ax.axhspan(-1, 1, color="0.9", zorder=0)
ax.set_xlabel("Cobertura de protección q (%), con m = 10 %"); ax.set_ylabel("Diferencia (cruces por mil nodos)")
ax.xaxis.set_major_formatter(FMT); ax.yaxis.set_major_formatter(FMT); ax.legend(loc="upper left")
panel(ax, "B")
guardar(fig, "c3_contrastes")

# Mapa de decisiones con eje q/m
cl = pd.read_csv(f"{NOM}/clasificacion_celdas.csv")
cl = cl[cl.margen == 1]
dec = []
for (m, q), x in iv.groupby(["m_ppm", "q_ppm"]):
    a = x.set_index("contraste")
    lo = min(a.loc["a_K", "li"], a.loc["a_U", "li"]); hi = max(a.loc["a_K", "ls"], a.loc["a_U", "ls"])
    if a.loc["a_K", "ls"] < -1 and a.loc["a_U", "ls"] < -1:
        d_ = "Grado"
    elif a.loc["a_K", "li"] > 1 and a.loc["a_U", "li"] > 1:
        d_ = "Nominación"
    elif max(abs(a.loc[c, "li"]) for c in ["eta", "a_K", "a_U"]) < 1 and max(abs(a.loc[c, "ls"]) for c in ["eta", "a_K", "a_U"]) < 1:
        d_ = "Empate"
    elif a.loc["a_K", "li"] > 0 and a.loc["a_U", "li"] > 0:
        d_ = "Nominación"
    elif a.loc["a_K", "ls"] < 0 and a.loc["a_U", "ls"] < 0:
        d_ = "Grado"
    else:
        d_ = "Indeterminado"
    dag = a.loc["eta", "li"] > 1
    dec.append(dict(m=m, q=q, qm=q / m, dec=d_, dag=dag))
dec = pd.DataFrame(dec)
dec.to_csv(f"{DER}/c3_decisiones.csv", index=False)
fig, ax = plt.subplots(figsize=(6.0, 2.4))
ms_ = sorted(dec.m.unique())
sty = {"Grado": dict(marker="s", color=POL["D"]), "Nominación": dict(marker="o", color=POL["K"]),
       "Empate": dict(marker="D", color="white", mec="black")}
for _, r in dec.iterrows():
    yi = ms_.index(r.m)
    s_ = sty[r.dec]
    ax.plot(r.qm, yi, ls="", ms=5.5, **s_)
    if r.dag:
        ax.text(r.qm, yi + 0.28, "†", ha="center", fontsize=9)
ax.axvspan(0.75, 0.9, color="0.92", zorder=0)
ax.set_yticks(range(len(ms_)), [f"{num(m / 1e4)} %" for m in ms_]); ax.set_ylim(-0.6, len(ms_) - 0.4)
ax.set_xlabel("Cupos por entrevista, q/m"); ax.set_ylabel("Entrevistas por episodio, m"); ax.xaxis.set_major_formatter(FMT)
ax.legend(handles=[Line2D([], [], ls="", ms=6, label=k, **v) for k, v in sty.items()] +
          [Line2D([], [], ls="", marker="$†$", color="black", ms=6, label="Sustitución supera a primera mención en más de 1")],
          loc="upper center", bbox_to_anchor=(0.5, -0.25), ncol=2, fontsize=7)
guardar(fig, "c3_mapa_qm")

# Ventaja relativa según q/m por familia
fc = pd.read_csv(f"{DER}/c3_familia_celdas.csv")
COL_M = {10000: "#C6DBEF", 25000: "#9ECAE1", 50000: "#4292C6", 100000: "#08519C"}
fig, axs = plt.subplots(1, 3, figsize=(6.5, 2.5), sharey=True)
for ax, f, letra in zip(axs, FAM, "ABC"):
    for m, x in fc[(fc.familia == f) & (fc.m_ppm <= 100000)].groupby("m_ppm"):
        x = x.sort_values("qm")
        ax.plot(x.qm, x.rel_a_K, marker="o", ms=3.2, lw=1.4, color=COL_M[m], label=f"m = {num(m / 1e4)} %")
    ax.axhline(0, color="0.3", lw=0.8); ax.axvspan(0.75, 0.9, color="0.92", zorder=0)
    ax.set_xlabel("Cupos por entrevista, q/m"); ax.xaxis.set_major_formatter(FMT); ax.yaxis.set_major_formatter(FMT)
    ax.text(0.5, 1.04, FAM_N[f], transform=ax.transAxes, ha="center", fontsize=8)
    panel(ax, letra)
axs[0].set_ylabel("Grado − sustitución\n(% de la carga con grado)")
axs[0].legend(loc="upper left", fontsize=6.8)
guardar(fig, "c3_ventaja_qm")

# Grado verdadero de entrevistados y nominados
gr = pd.read_csv(f"{DER}/c3_grado_entrevistados_nominados.csv")
fig, ax = plt.subplots(figsize=(5.0, 2.8))
for f in FAM:
    x = gr[gr.familia == f]
    ax.plot(x.m_ppm / 1e4, x["truth_egos:incident_degree"], color=FAM_C[f], marker=FAM_M[f], ms=4, lw=1.5)
    ax.plot(x.m_ppm / 1e4, x["truth_nominees:incident_degree"], color=FAM_C[f], marker=FAM_M[f], ms=4, lw=1.5, ls="--", mfc="white")
ax.set_xscale("log"); ax.xaxis.set_major_locator(FixedLocator([1, 2.5, 5, 10, 20, 40])); ax.xaxis.set_minor_locator(FixedLocator([]))
ax.xaxis.set_major_formatter(FMT); ax.yaxis.set_major_formatter(FMT)
ax.set_xlabel("Entrevistas por episodio, m (%)"); ax.set_ylabel("Grado incidente verdadero medio")
h = [Line2D([], [], color=FAM_C[f], marker=FAM_M[f], ls="", label=FAM_N[f]) for f in FAM]
h += [Line2D([], [], color="0.3", ls="-", label="Entrevistados"), Line2D([], [], color="0.3", ls="--", label="Nominados")]
ax.legend(handles=h, loc="upper center", bbox_to_anchor=(0.5, -0.22), ncol=3, fontsize=7)
guardar(fig, "c3_grado_entrevistados_nominados")

# Selección: cupos que cambian, relleno y grado según menciones
sp = pd.read_csv(f"{NOM}/seleccion_pareada.csv")
sp = sp[(sp.nivel == "catalogo") & (sp.m_ppm == 100000)].sort_values("q_ppm")
mn = pd.read_csv(f"{NOM}/menciones.csv")
mn = mn[(mn.m_ppm == 100000) & (mn.nivel == "catalogo")].iloc[0]
fig, axs = plt.subplots(1, 2, figsize=(6.5, 2.6), gridspec_kw=dict(wspace=0.55))
ax = axs[0]
ax.plot(sp.q_ppm / 1e4, sp.desacuerdo_pct, marker="o", ms=3.5, color="0.2", label="Cupos que cambian de persona entre reglas")
ax.plot(sp.q_ppm / 1e4, sp.relleno_U_pct_B, marker="s", ms=3.5, color=POL["U"], ls="--", label="Relleno con primera mención")
ax.plot(sp.q_ppm / 1e4, sp.relleno_K_pct_B, marker="^", ms=3.5, color=POL["K"], ls=":", label="Relleno con sustitución")
ax.set_xlabel("Cobertura de protección q (%), con m = 10 %"); ax.set_ylabel("Porcentaje de los cupos")
ax.xaxis.set_major_formatter(FMT); ax.yaxis.set_major_formatter(FMT)
ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.24), ncol=1, fontsize=6.8)
panel(ax, "A")
ax = axs[1]
vals = [mn.once_incident_degree_media, mn.twice_incident_degree_media, mn.three_plus_incident_degree_media]
ax.barh([2, 1, 0], vals, color=POL["K"], height=0.55)
for yi, v in zip([2, 1, 0], vals):
    ax.text(v + 0.8, yi, num(v, 1), va="center", fontsize=8)
ego = gr[gr.m_ppm == 100000]["truth_egos:incident_degree"].mean()
ax.axvline(ego, color=POL["D"], ls="--", lw=1)
ax.text(ego + 0.6, -0.45, f"entrevistados: {num(ego, 1)}", color=POL["D"], fontsize=7.5)
ax.set_yticks([2, 1, 0], ["Una vez", "Dos veces", "Tres o más"]); ax.set_ylim(-0.7, 2.5)
ax.set_xlabel("Grado incidente verdadero medio"); ax.set_ylabel("Menciones como primer contacto")
ax.grid(axis="y", visible=False); ax.xaxis.set_major_formatter(FMT)
panel(ax, "B")
guardar(fig, "c3_seleccion")

# Familias: beneficio frente al sorteo y efecto de la regla de nominación
fig, axs = plt.subplots(1, 2, figsize=(6.5, 2.5), sharey=True)
ax = axs[0]
x75 = fc[(fc.m_ppm == 100000) & (fc.q_ppm == 75000)].set_index("familia").loc[FAM]
for i, f in enumerate(FAM):
    for j, (p_, mk) in enumerate([("D", "s"), ("K", "o"), ("U", "^")]):
        v = x75.loc[f, "P"] - x75.loc[f, p_]
        ax.plot(v, 2 - i + (j - 1) * 0.18, marker=mk, color=POL[p_], ls="", ms=5.5, label=POL_N[p_] if i == 0 else None)
ax.set_yticks([2, 1, 0], [FAM_N[f] for f in FAM]); ax.set_xlabel("Cruces evitados por mil frente al sorteo poblacional (q = 7,5 %)")
ax.xaxis.set_major_formatter(FMT); ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.24), ncol=1, fontsize=7)
ax.grid(axis="y", visible=False); ax.set_ylim(-0.5, 2.5)
panel(ax, "A")
ax = axs[1]
for i, f in enumerate(FAM):
    for j, (q, mk, col) in enumerate([(75000, "o", "0.45"), (100000, "D", POL["U"])]):
        v = fc[(fc.familia == f) & (fc.m_ppm == 100000) & (fc.q_ppm == q)].eta.iloc[0]
        ax.plot(v, 2 - i + (j - 0.5) * 0.25, marker=mk, color=col, ls="", ms=5.5, label=f"q = {num(q / 1e4)} %" if i == 0 else None)
        ax.text(v + 0.4, 2 - i + (j - 0.5) * 0.25, num(v, 2), va="center", fontsize=7.2)
ax.axvspan(-1, 1, color="0.9", zorder=0); ax.axvline(0, color="0.3", lw=0.8)
ax.set_xlabel("Primera mención − sustitución (cruces por mil)"); ax.set_xlim(-1.5, 15)
ax.xaxis.set_major_formatter(FMT); ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.22), ncol=2, fontsize=7.5)
ax.grid(axis="y", visible=False)
panel(ax, "B")
guardar(fig, "c3_familias")

# Cobertura aleatoria equivalente
P = pd.read_csv(f"{DER}/c3_sorteo_por_q.csv")
ce = pd.read_csv(f"{DER}/c3_cobertura_equivalente.csv")
fig, ax = plt.subplots(figsize=(5.4, 2.9))
ax.plot(P.q_ppm / 1e4, P.P, color=POL["P"], marker="o", ms=3, label=POL_N["P"])
ax.plot(ce.q_ppm / 1e4, ce.D, color=POL["D"], marker="s", ms=3.5, label=POL_N["D"] + " (m = 10 %)")
ax.plot(ce.q_ppm / 1e4, ce.K, color=POL["K"], marker="o", ms=3.5, label=POL_N["K"] + " (m = 10 %)")
for q in [10000, 25000, 50000]:
    r = ce[ce.q_ppm == q].iloc[0]
    ax.annotate("", xy=(r.eq_D, r.D), xytext=(q / 1e4, r.D), arrowprops=dict(arrowstyle="->", color=POL["D"], lw=0.9))
    ax.text((q / 1e4 + r.eq_D) / 2, r.D + 6, f"{num(r.eq_D, 1)} %", color=POL["D"], fontsize=7.2, ha="center")
ax.set_xlabel("Cobertura de protección q (%)"); ax.set_ylabel("Cruces entre comunidades por mil nodos")
ax.xaxis.set_major_formatter(FMT); ax.yaxis.set_major_formatter(FMT); ax.legend(loc="lower left")
guardar(fig, "c3_cobertura_equivalente")

# Hitos con intervalos puntuales
hi = pd.read_csv(f"{DER}/c3_hitos.csv")
fig, axs = plt.subplots(1, 2, figsize=(6.5, 2.6))
ax = axs[0]
for q, col in [(50000, "#9ECAE1"), (75000, "0.45"), (100000, POL["U"])]:
    x = hi[(hi.q_ppm == q) & (hi.contraste == "U-K")].sort_values("tiempo")
    ax.fill_between(x.tiempo, x.li, x.ls, color=col, alpha=0.3, lw=0)
    ax.plot(x.tiempo, x.est, color=col, marker="o", ms=2.5, label=f"q = {num(q / 1e4)} %")
ax.axhspan(-1, 1, color="0.92", zorder=0); ax.axhline(0, color="0.3", lw=0.8)
ax.set_xlabel("Tiempo de simulación"); ax.set_ylabel("Primera mención − sustitución\n(cruces acumulados por mil)")
ax.xaxis.set_major_formatter(FMT); ax.yaxis.set_major_formatter(FMT); ax.legend(loc="upper left")
panel(ax, "A")
ax = axs[1]
for c, col, mk in [("D-K", POL["K"], "o"), ("D-U", POL["U"], "^")]:
    x = hi[(hi.q_ppm == 75000) & (hi.contraste == c)].sort_values("tiempo")
    ax.fill_between(x.tiempo, x.li, x.ls, color=col, alpha=0.25, lw=0)
    ax.plot(x.tiempo, x.est, color=col, marker=mk, ms=2.5,
            label="Grado − sustitución" if c == "D-K" else "Grado − primera mención")
ax.axhspan(-1, 1, color="0.92", zorder=0); ax.axhline(0, color="0.3", lw=0.8)
ax.set_xlabel("Tiempo de simulación"); ax.set_ylabel("Diferencia con q = 7,5 %\n(cruces acumulados por mil)")
ax.xaxis.set_major_formatter(FMT); ax.yaxis.set_major_formatter(FMT); ax.legend(loc="upper left")
panel(ax, "B")
guardar(fig, "c3_hitos")

# Fracción activa en las tres campañas (versión simplificada de la matriz temporal)
mt = pd.read_csv(f"{NOM}/matriz_temporal_campanas.csv")
camp = [("V2", "Exploración"), ("V3", "Saturación"), ("R4", "Nominación")]
fig, axs = plt.subplots(2, 3, figsize=(6.5, 3.9), sharex=True, sharey=True)
for j, (cid, cn) in enumerate(camp):
    for i, q in enumerate([5.0, 10.0]):
        ax = axs[i, j]
        x = mt[(mt.campana == cid) & (mt.cobertura_pct == q)]
        for b_ in ["0", "P", "D", "K"] + (["U"] if cid == "R4" else []):
            xb = x[x.brazo == b_].sort_values("hito")
            if len(xb):
                ax.plot(5 * xb.hito, xb.activos_pct, color=POL[b_], lw=1.4 if b_ != "0" else 1.0,
                        ls="-" if b_ != "U" else "--", label=POL_N[b_])
        ax.text(0.97, 0.06, f"{cn} · q = {num(q)} %", transform=ax.transAxes, ha="right", fontsize=8.2,
                bbox=dict(facecolor="white", edgecolor="none", pad=1.5))
        ax.xaxis.set_major_formatter(FMT); ax.yaxis.set_major_formatter(FMT)
        if j == 0:
            ax.set_ylabel("Nodos activos (%)")
        if i == 1:
            ax.set_xlabel("Seguimiento (% del horizonte)")
h = [Line2D([], [], color=POL[b], ls="--" if b == "U" else "-", label=POL_N[b]) for b in ["0", "P", "D", "K", "U"]]
fig.legend(handles=h, loc="lower center", ncol=3, bbox_to_anchor=(0.5, -0.09), fontsize=7)
guardar(fig, "prevalencia_campanas")
print("figuras listas en", OUT)
