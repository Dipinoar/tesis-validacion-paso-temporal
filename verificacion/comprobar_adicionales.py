"""Reproduce la prueba del capítulo 7 y las comprobaciones posteriores del apéndice C."""
import csv
import json
from math import isclose

import pandas as pd
from scipy.stats import t

import analysis_cv
from rutas import SALIDAS, TABLAS

CV = TABLAS / "evaluacion_cv"
NOMINACION = TABLAS / "nominacion"
DESTINO = SALIDAS / "evaluacion_cv"


def cotejar(actual, esperado, ruta="primario"):
    """Tolera redondeo numérico y exige coincidencia exacta de huellas y decisiones."""
    if isinstance(esperado, dict):
        if actual.keys() != esperado.keys():
            raise ValueError(f"Campos distintos en {ruta}")
        for clave, valor in esperado.items():
            cotejar(actual[clave], valor, f"{ruta}.{clave}")
    elif isinstance(esperado, float):
        if not isclose(actual, esperado, rel_tol=1e-10):
            raise ValueError(f"Diferencia numérica en {ruta}")
    elif actual != esperado:
        raise ValueError(f"No coincide {ruta}")


def comprobar_primario():
    """Ejecuta el programa original y coteja los resultados y las cuatro huellas."""
    analysis_cv.main([
        "--input", str(CV / "validation-summary.json"),
        "--manifest", str(CV / "validation.json"),
        "--grid", str(CV / "diseno_180_estratos.csv"),
        "--output", str(DESTINO),
    ])
    esperado = json.loads((CV / "primario.json").read_bytes())
    actual = json.loads((DESTINO / "primario.json").read_bytes())
    cotejar(actual, esperado)


def bilateral(datos, variable, estratos, n, alfa):
    """Media equiponderada e intervalo de Welch–Satterthwaite entre grafos."""
    grupos = datos.groupby(["profile_id", "N"])[variable]
    if len(grupos) != estratos or not grupos.count().eq(n).all() or not datos.graph_id.is_unique:
        raise ValueError(f"Se esperaban {estratos} estratos de {n} grafos distintos")
    v = grupos.var() / n
    gl = v.sum()**2 / ((v**2).sum() / (n - 1))
    media = grupos.mean().mean()
    radio = t.ppf(1 - alfa / 2, gl) * v.sum()**0.5 / estratos
    print(f"{variable}  {media:+.6f}  [{media-radio:+.6f}, {media+radio:+.6f}]")


def evaluacion_cv():
    datos = pd.read_csv(DESTINO / "por_grafo.csv")
    cv = datos.melt("objetivo", ["cv_0", "cv_1"]).groupby("objetivo").value
    tabla = cv.agg(["count", "mean", "min", "max"])
    print("CV inicial por nivel objetivo")
    print(tabla.to_string())
    print("Desviación máxima de la media", abs(tabla["mean"] - tabla.index).max())
    exceso = -datos.D_menos_R
    print("Proporción del exceso sobre el grado en los cuatro niveles superiores",
          exceso[datos.objetivo > 0.40].sum() / exceso.sum())
    print("Intervalos bilaterales posteriores con Bonferroni para dos contrastes")
    for nombre in ("D_menos_R", "K_menos_R"):
        bilateral(datos, nombre, 180, 8, 0.05 / 2)


def sensibilidad_piloto():
    with (NOMINACION / "originales.csv").open(encoding="utf-8", newline="") as archivo:
        piloto = {fila["grafo"] for fila in csv.DictReader(archivo) if fila["fase"] == "piloto"}
    datos = pd.read_parquet(
        NOMINACION / "tablas/contrastes_por_grafo.parquet",
        filters=[("m_ppm", "==", 100000), ("q_ppm", "==", 75000)],
        columns=["graph_id", "profile_id", "N", "eta"],
    )
    if len(piloto) != 60 or not piloto.issubset(datos.graph_id):
        raise ValueError("Los 60 grafos del piloto deben estar en la celda principal")
    print("Nominación original y sensibilidad posterior sin el piloto de selección")
    bilateral(datos, "eta", 30, 32, 0.04 / 3)
    bilateral(datos[~datos.graph_id.isin(piloto)], "eta", 30, 30, 0.04 / 3)


if __name__ == "__main__":
    comprobar_primario()
    evaluacion_cv()
    sensibilidad_piloto()
