"""Cotejo independiente de las 15 filas con los errores medios por decisión.

Uso: python3 -B verificar.py CARPETA_RESULTADOS ARCHIVO_CSV_15 FASE
La fase es exploracion o validacion. Requiere NumPy y SciPy. Solo lee archivos.
"""
import argparse
import csv
import gzip
import math
from collections import Counter
from pathlib import Path

import numpy as np
from scipy.special import betaln, hyp2f1
from scipy.stats import t as student

MECANISMOS = ("mas_externos", "mas_internos", "cor_baja", "cor_alta", "simetrico")
CLAVES = [(m, e) for m in MECANISMOS for e in (0.05, 0.10, 0.20)]
MEZCLAS = (15, 20, 25)
CAMPOS = ("fase mecanismo tasa familia redes basico eam ganancia ee gl li95 ls95 p "
          "li12 ls12 p12 li15 ls15 p15 resultado15 log10_p log10_p15").split()
ESTIMADORES = "ganancia ee gl li95 ls95".split()


def exigir(condicion, mensaje):
    if not condicion:
        raise ValueError(mensaje)


def cotejar(fila, esperado, campos, contexto):
    for nombre in campos:
        a, b = float(fila[nombre]), float(esperado[nombre])
        probabilidad = nombre in ("p", "p12", "p15")
        if probabilidad:
            exigir(0 <= a <= 1, f"{contexto}: probabilidad fuera de rango en {nombre}")
        exigir(math.isfinite(a) and math.isfinite(b) and
               math.isclose(a, b, rel_tol=2e-8 if probabilidad else 1e-9,
                            abs_tol=1e-305 if probabilidad else 1e-10),
               f"{contexto}: {nombre} observado {a}, esperado {b}")


def tabla(ruta, fase, claves, ampliada=False):
    filas = {}
    with ruta.open(encoding="utf-8-sig", newline="") as f:
        lector = csv.DictReader(f)
        if ampliada:
            exigir(sorted(lector.fieldnames or []) == sorted(CAMPOS),
                   f"Cabecera inesperada en {ruta}")
        for fila in lector:
            exigir(fila["fase"] == fase, f"Otra fase en {ruta}")
            if ruta.name == "resumen.csv" and (int(fila["mezcla"]) != 0
                                                or fila["mecanismo"] == "exacto"):
                continue
            k = (fila["mecanismo"], float(fila["tasa"]))
            exigir(int(fila.get("mezcla", 0)) == 0 and int(fila["redes"]) == 1800,
                   f"{ruta}: diseño distinto en {k}")
            exigir(k not in filas, f"{ruta}: fila duplicada {k}")
            filas[k] = fila
    exigir(set(filas) == set(claves), f"{ruta}: faltan o sobran contrastes")
    return filas


def log_p_bilateral(t, gl):
    p = 2 * student.sf(abs(t), gl)
    if p > 1e-250:
        return math.log(p)
    # Para colas extremas se evalúa el logaritmo de la beta incompleta
    # regularizada I_x(gl/2, 1/2), sin elevar x a una potencia grande.
    a = gl / 2
    x = gl / (gl + t*t)
    return (a*math.log(x) - math.log(a) - betaln(a, 0.5)
            + math.log(hyp2f1(a, 0.5, a+1, x)))


def calcular(ruta):
    columnas = ["basico"] + [f"{m}_{round(e*100):02d}" for m, e in CLAVES]
    eventos, grupos = {}, {}
    with gzip.open(ruta, "rt", encoding="utf-8-sig", newline="") as f:
        for r in csv.DictReader(f):
            red, mezcla = r["grafo"], int(r["mezcla_pct"])
            exigir(mezcla in MEZCLAS and grupos.setdefault(red, mezcla) == mezcla,
                   f"Mezcla inconsistente en {red}")
            k = int(r["l"]), int(r["m_ppm"])
            por_red = eventos.setdefault(red, {})
            exigir(k not in por_red, f"Decisión duplicada en {red}")
            por_red[k] = [float(r[n]) for n in columnas]
    exigir(Counter(grupos.values()) == {j: 600 for j in MEZCLAS},
           "Se requieren 600 redes por mezcla")
    cuotas = {(l, m) for l in (0, 1) for m in (60000, 70000, 80000, 90000)}
    exigir(all(set(d) == cuotas for d in eventos.values()), "Se requieren ocho decisiones por red")
    ids = sorted(eventos, key=lambda g: (grupos[g], g))
    errores = np.array([list(eventos[g].values()) for g in ids], dtype=float)
    exigir(np.isfinite(errores).all() and np.all(errores >= 0), "Error absoluto inválido")
    # Orden de las dimensiones: mezcla, red, decisión, predictor.
    red = errores.reshape(3, 600, 8, len(columnas)).mean(axis=2)
    medias = red.mean(axis=(0, 1))
    dif = red[:, :, :1] - red[:, :, 1:]
    ganancia = dif.mean(axis=1).mean(axis=0)
    var = dif.var(axis=1, ddof=1) / (9 * 600)
    ee = var.sum(axis=0)**0.5
    gl = var.sum(axis=0)**2 / (var**2 / 599).sum(axis=0)
    exigir(np.all(ee > 0) and np.isfinite(gl).all(), "Dispersión no estimable")
    margen = {n: ee * student.isf(0.05 / (2 * n), gl) for n in (1, 12, 15)}
    estimaciones = {}
    for i, k in enumerate(CLAVES):
        g = ganancia[i]
        lp = log_p_bilateral(g / ee[i], gl[i])
        z = dict(basico=medias[0], eam=medias[i+1], ganancia=g, ee=ee[i], gl=gl[i],
                 li95=g-margen[1][i], ls95=g+margen[1][i], p=math.exp(lp),
                 log10_p=lp/math.log(10), log10_p15=min(0, lp + math.log(15))/math.log(10))
        for n in (12, 15):
            if n == 12 and k[0] == "simetrico":
                continue
            z[f"li{n}"] = g - margen[n][i]
            z[f"ls{n}"] = g + margen[n][i]
            z[f"p{n}"] = math.exp(min(0, lp + math.log(n)))
            z[f"resultado{n}"] = ("mejora" if z[f"li{n}"] > 0 else
                                  "empeora" if z[f"ls{n}"] < 0 else "inconcluso")
        estimaciones[k] = z
    return estimaciones


def verificar(directorio, csv15, fase):
    esperados = calcular(directorio / "medias_decision.csv.gz")
    ampliada = tabla(csv15, fase, CLAVES, True)
    originales = tabla(directorio / "contrastes.csv", fase, [k for k in CLAVES if k[0] != "simetrico"])
    resumen = tabla(directorio / "resumen.csv", fase, CLAVES)
    for k, z in esperados.items():
        r = ampliada[k]
        sim = k[0] == "simetrico"
        exigir(r["familia"] == ("secundaria" if sim else "primaria"), f"{k}: familia incorrecta")
        cotejar(resumen[k], z, ESTIMADORES + ["basico", "eam"], f"resumen.csv {k}")
        cotejar(r, z, ESTIMADORES + ["basico", "eam", "p", "li15", "ls15", "p15"], f"{csv15} {k}")
        cotejar(r, z, ["log10_p", "log10_p15"], f"{csv15} {k}")
        exigir(r["resultado15"] == z["resultado15"], f"{k}: calificación incorrecta")
        if sim:
            exigir(all(r[x] == "" for x in ("li12", "ls12", "p12")),
                   f"{k}: el escenario simétrico no integra la familia de doce")
            continue
        cotejar(r, z, ("li12", "ls12", "p12"), f"{csv15} {k}")
        orig = originales[k]
        cotejar(orig, z, ESTIMADORES, f"contrastes.csv {k}")
        prim = dict(li12=orig["li_familiar"], ls12=orig["ls_familiar"], p12=orig["p_bonf"])
        cotejar(prim, z, ("li12", "ls12", "p12") if fase == "validacion" else ("li12", "ls12"),
                f"contrastes.csv {k}")
        if fase == "validacion":
            exigir(orig["conclusion"] == z["resultado12"], f"{k}: conclusión primaria distinta")
    print(f"Verificación numérica correcta ({fase}). 14.400 decisiones en 1.800 redes, "
          "12 contrastes primarios, 3 secundarios y Bonferroni para 15.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("resultados", type=Path)
    parser.add_argument("csv15", type=Path)
    parser.add_argument("fase", choices=("exploracion", "validacion"))
    args = parser.parse_args()
    verificar(args.resultados, args.csv15, args.fase)
