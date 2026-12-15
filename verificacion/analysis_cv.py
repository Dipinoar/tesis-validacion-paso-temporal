"""Análisis de V4 para los 1.440 grafos completos. Requiere SciPy.

La entrada es una lista JSON auditada, un diccionario por grafo con graph_id,
profile_id, N, g, observations (dos filas del episodio 0 a m=100000) y
outcomes (los ocho desenlaces de D y K a m=100000, q=75000). Los controles
históricos y el piloto de calibración quedan fuera de la población de estudio.
"""

from __future__ import annotations

import argparse
from collections import defaultdict
import csv
import hashlib
import io
import json
import math
from pathlib import Path
from statistics import fmean, variance

from scipy.stats import t

GRID_SHA256 = "61bf3752a44c3be2d54b3ef5eaf1f975cdde23f26ce905488af938b0fbf010e4"
POLICIES = {"degree_egos": "D", "acquaintance_nominees": "K"}
N_STRATA, G = 180, 8
N_GRAPHS = N_STRATA * G
OBS = (0, 1)
BLOCKS = tuple((obs_id, d) for obs_id in OBS for d in (0, 1))
KEYS = ("graph_id", "profile_id", "N", "g")
ALPHA = 0.05


def require(ok, msg):
    if not ok:
        raise ValueError(msg)


def integer(record, field):
    x = record[field]
    require(type(x) is int and x >= 0, f"Se esperaba un entero no negativo en {field}")
    return x


def grid(raw):
    require(
        hashlib.sha256(raw).hexdigest() == GRID_SHA256,
        "El catálogo no corresponde al diseño congelado",
    )
    rows = csv.DictReader(io.StringIO(raw.decode()))
    result = {
        r["estrato"]: dict(
            objetivo=float(r["objetivo"]),
            familia=r["familia"],
            h=float(r["h"]),
            mezcla_pct=int(r["mezcla_pct"]),
            N=int(r["N"]),
        )
        for r in rows
    }
    require(len(result) == N_STRATA, "Número incorrecto de estratos")
    return result


def choose(row, n):
    """CV de vecinos únicos. Comparación exacta por enteros, incluido el empate."""
    m, s, q = (integer(row, "ego_score_" + name) for name in ("count", "sum", "sum_sq"))
    require(m * 10 == n and row.get("M", m) == m, "Tamaño de entrevista incorrecto")
    require(
        s * s <= m * q and s <= q <= s * (n - 1) and (q - s) % 2 == 0,
        "Momentos incompatibles con grados enteros no negativos",
    )
    if s == 0:
        return None, "D"
    return math.sqrt(m * q - s * s) / s, "D" if 25 * m * q <= 29 * s * s else "K"


def summarize_graph(graph, strata):
    gid, profile = graph["graph_id"], graph["profile_id"]
    n, g = integer(graph, "N"), integer(graph, "g")
    require(
        isinstance(gid, str)
        and gid
        and profile in strata
        and n == strata[profile]["N"]
        and g < G,
        f"Identidad fuera del diseño de validación para {gid}",
    )

    def check_row(row):
        require(
            all(k not in row or row[k] == graph[k] for k in KEYS),
            f"Fila de otro grafo en {gid}",
        )
        require(row.get("m_ppm", 100000) == 100000, "Cuota de entrevistas incorrecta")
        obs_id = integer(row, "l")
        require(obs_id in OBS, "Observación fuera del diseño")
        return obs_id

    obs = {}
    for r in graph["observations"]:
        obs_id = check_row(r)
        require(
            obs_id not in obs and r.get("episode", 0) == 0,
            "Entrevista repetida o posterior al episodio cero",
        )
        obs[obs_id] = choose(r, n)
    require(len(obs) == 2, "Falta una entrevista inicial")

    y = {}
    for r in graph["outcomes"]:
        obs_id, d = check_row(r), integer(r, "d")
        policy = POLICIES.get(r["policy"])
        require(
            (obs_id, d) in BLOCKS and policy and (obs_id, d, policy) not in y,
            "Bloque repetido o ajeno al diseño",
        )
        require(
            r.get("q_ppm", 75000) == 75000 and r.get("is_final", True) is True,
            "Cobertura incorrecta o ejecución parcial",
        )
        y[obs_id, d, policy] = integer(r, "intercommunity_infections")
    require(len(y) == 8, "Falta una de las ocho trayectorias del grafo")
    # La diferencia se calcula antes de reescalar. Cada observación elige una
    # política para sus dos réplicas, independientemente de sus desenlaces.
    D, K = [sum(y[obs_id, d, p] for obs_id, d in BLOCKS) for p in ("D", "K")]
    R = sum(y[obs_id, d, obs[obs_id][1]] for obs_id, d in BLOCKS)

    def scale(count):
        return 1000 * count / (4 * n)

    return {
        **{k: graph[k] for k in KEYS},
        **strata[profile],
        "cv_0": obs[0][0],
        "cv_1": obs[1][0],
        "regla_0": obs[0][1],
        "regla_1": obs[1][1],
        "cambio": int(obs[0][1] != obs[1][1]),
        "elige_D": sum(v[1] == "D" for v in obs.values()),
        "suma_cero": sum(v[0] is None for v in obs.values()),
        "D": scale(D),
        "K": scale(K),
        "R": scale(R),
        "D_menos_R": scale(D - R),
        "K_menos_R": scale(K - R),
        "D_menos_K": scale(D - K),
    }


def validated_graphs(data, strata, manifest=None):
    require(
        isinstance(data, list) and len(data) == N_GRAPHS,
        "Se requieren exactamente 1.440 grafos",
    )
    rows = [summarize_graph(x, strata) for x in data]
    require(len({r["graph_id"] for r in rows}) == N_GRAPHS, "graph_id duplicado")
    require(
        {(r["profile_id"], r["g"]) for r in rows}
        == {(s, g) for s in strata for g in range(G)},
        "Faltan grafos o hay duplicados dentro de los estratos",
    )
    if manifest is not None:
        require(
            manifest["phase"] == "validation"
            and manifest["grid_sha256"] == GRID_SHA256,
            "El manifiesto pertenece a otra etapa o diseño",
        )
        require(
            {(arm["policy"], arm["m_ppm"], arm["q_ppm"]) for arm in manifest["arms"]}
            == {(p, 100000, 75000) for p in POLICIES}
            and len(manifest["arms"]) == 2,
            "El manifiesto no corresponde a los brazos D y K",
        )
        graphs = manifest["graphs"]

        def ids(records):
            return {tuple(row[k] for k in KEYS) for row in records}

        require(
            len(graphs) == N_GRAPHS and ids(graphs) == ids(rows),
            "Las identidades difieren del manifiesto",
        )
        require(
            len({int(r["graph_seed"]) for r in graphs}) == N_GRAPHS,
            "Semilla de grafo repetida en el manifiesto",
        )
    return sorted(rows, key=lambda r: (r["profile_id"], r["g"]))


def inference(groups):
    """Una media por grafo. Los grupos son estratos del mismo peso."""
    k = len(groups)
    means = [fmean(x) for x in groups]
    mu = fmean(means)
    v = [variance(x) / len(x) / k**2 for x in groups]
    total = math.fsum(v)
    if total == 0:
        # Una coincidencia exacta con el brazo fijo equivale a un empate.
        # Sin variación residual y sin coincidencia, no hay estimación de gl.
        tie = all(x == 0 for x in means)
        return dict(
            media=mu,
            ee=0.0,
            gl=None,
            limite_inferior=0.0 if tie else None,
            estado="empate_observado" if tie else "varianza_nula",
        )
    df = total**2 / math.fsum(w**2 / (len(x) - 1) for w, x in zip(v, groups))
    low = mu - float(t.isf(ALPHA / 2, df)) * math.sqrt(total)
    return dict(
        media=mu, ee=math.sqrt(total), gl=df, limite_inferior=low, estado="estimado"
    )


def primary(rows):
    groups = defaultdict(list)
    for r in rows:
        groups[r["profile_id"]].append(r)
    require(
        len(groups) == N_STRATA and all(len(x) == G for x in groups.values()),
        "Análisis parcial no permitido",
    )
    contrasts = {
        k: inference([[r[k] for r in group] for group in groups.values()])
        for k in ("D_menos_R", "K_menos_R")
    }
    low = [c["limite_inferior"] for c in contrasts.values()]
    lower = None if None in low else min(low)
    return {
        "unidad": "cruces acumulados por mil nodos",
        "grafos": len(rows),
        "estratos": len(groups),
        "trayectorias": 8 * len(rows),
        "grafos_con_cambio": sum(r["cambio"] for r in rows),
        "observaciones_suma_cero": sum(r["suma_cero"] for r in rows),
        "cobertura_conjunta_nominal": 1 - ALPHA,
        "nivel_unilateral": 1 - ALPHA / 2,
        "contrastes": contrasts,
        "ganancia_frente_a_mejor_fija": min(c["media"] for c in contrasts.values()),
        "limite_inferior_frente_a_mejor_fija": lower,
        "superioridad_conjunta": lower is not None and lower > 0,
        "ambos_limites_superan_uno": lower is not None and lower > 1,
    }


def secondary(rows):
    """Resúmenes descriptivos de subgrupos fijados antes de los desenlaces."""
    groups = defaultdict(list)
    for r in rows:
        for fields in [
            (),
            ("objetivo",),
            ("familia",),
            ("mezcla_pct",),
            ("N",),
            ("familia", "objetivo"),
            ("profile_id",),
        ]:
            groups[
                (
                    "+".join(fields) or "total",
                    "/".join(str(r[k]) for k in fields) or "todos",
                )
            ].append(r)
        if r["objetivo"] in (0.38, 0.40, 0.42):
            groups[("zona_central", "0.38/0.40/0.42")].append(r)
    out = []
    for (group, level), part in sorted(groups.items()):
        cvs = [r[k] for r in part for k in ("cv_0", "cv_1") if r[k] is not None]
        out.append(
            {
                "grupo": group,
                "nivel": level,
                "grafos": len(part),
                "cv_min": min(cvs, default=None),
                "cv_medio": fmean(cvs) if cvs else None,
                "cv_max": max(cvs, default=None),
                "observaciones_suma_cero": sum(r["suma_cero"] for r in part),
                "proporcion_D": fmean(r["elige_D"] for r in part) / 2,
                "grafos_con_cambio": sum(r["cambio"] for r in part),
                "proporcion_cambio": fmean(r["cambio"] for r in part),
                **{
                    k: fmean(r[k] for r in part)
                    for k in ("D", "K", "R", "D_menos_R", "K_menos_R", "D_menos_K")
                },
            }
        )
    return out


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--input", type=Path, required=True)
    p.add_argument(
        "--grid", type=Path, default=Path(__file__).with_name("diseno_180_estratos.csv")
    )
    p.add_argument(
        "--manifest",
        type=Path,
        help="Verifica las identidades y las semillas del catálogo",
    )
    p.add_argument("--output", type=Path, required=True)
    args = p.parse_args(argv)
    raw = args.input.read_bytes()
    catalog = args.manifest.read_bytes() if args.manifest else None
    rows = validated_graphs(
        json.loads(raw),
        grid(args.grid.read_bytes()),
        json.loads(catalog) if catalog is not None else None,
    )
    result = primary(rows)
    result.update(
        sha256_entrada=hashlib.sha256(raw).hexdigest(),
        sha256_diseno=GRID_SHA256,
        sha256_manifiesto=hashlib.sha256(catalog).hexdigest()
        if catalog is not None
        else None,
        sha256_analisis=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
    )
    text = json.dumps(result, ensure_ascii=False, indent=2, allow_nan=False) + "\n"
    args.output.mkdir(parents=True, exist_ok=True)
    for name, records in [("por_grafo.csv", rows), ("subgrupos.csv", secondary(rows))]:
        with (args.output / name).open("w", encoding="utf-8", newline="") as stream:
            w = csv.DictWriter(stream, fieldnames=list(records[0]))
            w.writeheader()
            w.writerows(records)
    (args.output / "primario.json").write_text(text, encoding="utf-8")
    print(text, end="")


if __name__ == "__main__":
    main()
