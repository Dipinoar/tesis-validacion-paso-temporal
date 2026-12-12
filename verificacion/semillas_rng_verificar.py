"""Comprueba el generador, las semillas y la cadena de huellas descritos en las secciones 3.2 y 3.5.1 y en el apéndice D.

1. Philox4x32-10, implementado desde el algoritmo publicado, reproduce el vector de referencia que exige el motor.
2. La configuración productiva de la primera campaña declara philox4x32-10-v1 y su huella figura en sus 128 manifiestos.
3. Las semillas de las tres campañas se reproducen desde su esquema y sus coordenadas, que no incluyen q, m ni la política.
4. Cadena de huellas de la tercera campaña: protocolo -> especificación y manifiesto -> sello de cada grafo.

Las partes 1 y 3 y la huella del protocolo publicado en datos/nominacion usan solo material público. Las demás
necesitan el código y los registros de producción (rutas.CODIGO, manifiestos y sellos) y se omiten si faltan.
"""
import glob
import hashlib
import json
import subprocess

import pyarrow.parquet as pq

from rutas import CODIGO, EXPLORACION, NOMINACION, SATURACION, TABLAS

RAIZ_PRIMERA = 2026101803  # semilla raíz de la primera campaña (esquema campaign-v2-seed-v1)
NS_SATURACION = "thesis-saturation-production-20261120-v1"
NS_NOMINACION = "thesis-v3-nominacion-production-20261127-v1"
CONFIG_PRIMERA = "fa990dfa9e7461c9184a6e270cbab097c21aaf4f07e65e7e4b41e290fc5e1603"
PROTOCOLO = "5caefbc086945351a415eb4d0c3988dd991e698cc856ff0205a016cd9c7ff45e"
ESPECIFICACION = "ec3ba9ebe54115cd86951781c55700252ecb7ac22761de34a45c024aea84a5ae"
MANIFIESTO = "e9b5183e21796f56202f1582861506822dcc5b0b7860d9547d694216b66dbde9"
MASK = 0xFFFFFFFF


def philox4x32_10(c, k0, k1):
    c = list(c)
    for r in range(10):
        if r:
            k0, k1 = (k0 + 0x9E3779B9) & MASK, (k1 + 0xBB67AE85) & MASK
        p0, p1 = 0xD2511F53 * c[0], 0xCD9E8D57 * c[2]
        c = [(p1 >> 32) ^ c[1] ^ k0, p1 & MASK, (p0 >> 32) ^ c[3] ^ k1, p0 & MASK]
    return c


def canon(x):
    return json.dumps(x, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode()


def semilla(esquema, raiz, dominio, *coordenadas):
    """Primeros 8 bytes (big endian) del SHA-256 de [esquema, raíz, dominio, *coordenadas] en JSON canónico."""
    return int.from_bytes(hashlib.sha256(canon([esquema, raiz, dominio, *coordenadas])).digest()[:8], "big")


def sha(path):
    return hashlib.sha256(open(path, "rb").read()).hexdigest()


def archivos(carpeta, patron):
    return sorted(glob.glob(f"{carpeta}/{patron}"))


def contar(filas, prueba):
    ok = sum(1 for f in filas if prueba(f))
    return ok, len(filas) - ok


# 1. Vector de referencia (contador y clave nulos), el mismo que exige src/simulation.cpp.
kat = philox4x32_10([0, 0, 0, 0], 0, 0)
print("1. Philox4x32-10 con contador y clave nulos:", " ".join(f"{w:08x}" for w in kat),
      kat == [0x6627E8D5, 0xE169C58D, 0xBC57AC4C, 0x9B00DBD8])

# 2. Configuración de la primera campaña (registro de producción, no público).
cfg_path = CODIGO / "deploy/oci/.state/prod-2026-11-06/productive-config.oci.json"
manifiestos = archivos(EXPLORACION, "shard-*-of-128/manifest.json")
if cfg_path.is_file() and manifiestos:
    cfg = json.load(open(cfg_path))
    h = hashlib.sha256(canon(cfg)).hexdigest()
    usados = {json.load(open(f))["configSha256"] for f in manifiestos}
    print("2. configuración", h[:12], "esperada", h == CONFIG_PRIMERA,
          "| generador", cfg["decisions"]["generatorVersions"]["value"]["rng"],
          "| raíz", cfg["decisions"]["rootSeed"]["value"],
          f"| huella en los {len(manifiestos)} manifiestos", usados == {h})
else:
    print("2. omitido: faltan la configuración de producción o los manifiestos de los fragmentos")

# 3. Semillas.
fragmentos = archivos(EXPLORACION, "shard-*-of-128")
if fragmentos:
    grafos, trayectorias = [], []
    for d in fragmentos:
        esc = (pq.read_table(f"{d}/scenarios.parquet", columns=["scenarioId", "pairedDesignId"]).to_pandas()
                 .drop_duplicates().rename(columns={"scenarioId": "scenario_id"}))
        red = pq.read_table(f"{d}/networks.parquet",
                            columns=["task_id", "scenario_id", "network_size", "graph_index", "graphSeed"]).to_pandas()
        grafos += red.merge(esc, on="scenario_id").to_dict("records")
        tray = pq.read_table(f"{d}/outcomes.parquet",
                             columns=["task_id", "trajectory_index", "initial_state_seed", "observation_seed",
                                      "policy_seed", "dynamics_seed"]).to_pandas().drop_duplicates()
        trayectorias += tray.merge(red[["task_id", "network_size", "graph_index", "scenario_id"]], on="task_id") \
                            .merge(esc, on="scenario_id").to_dict("records")

    def base1(r):
        return (r["pairedDesignId"], int(r["network_size"]), int(r["graph_index"]))

    print("3a. primera campaña, semillas de grafo (filas, coinciden/difieren):",
          contar(grafos, lambda r: semilla("campaign-v2-seed-v1", RAIZ_PRIMERA, "graph", *base1(r)) == int(r["graphSeed"])))
    dominios = ("initial_state", "observation", "policy", "dynamics")
    print("3b. primera campaña, cuartetos de trayectoria (tarea x trayectoria):",
          contar(trayectorias, lambda r: all(
              semilla("campaign-v2-seed-v1", RAIZ_PRIMERA, dom, *base1(r), int(r["trajectory_index"])) == int(r[f"{dom}_seed"])
              for dom in dominios)))
else:
    print("3a-b. omitido: no se encontraron fragmentos de la primera campaña en", EXPLORACION)

BLOQUE = ["profile_id", "N", "g", "l", "d", "graph_seed", "initial_state_seed", "dynamics_seed"]


def bloques(carpeta, ns):
    filas = []
    for f in archivos(carpeta, "graph_*/outcomes.parquet"):
        filas += pq.read_table(f, columns=BLOQUE).to_pandas().drop_duplicates().to_dict("records")

    def prueba(r):
        b = (r["profile_id"], int(r["N"]), int(r["g"]))
        esperado = (semilla("campaign-v3-seed-v1", ns, "graph", *b),
                    semilla("campaign-v3-seed-v1", ns, "initial_state", *b, int(r["l"]), int(r["d"])),
                    semilla("campaign-v3-seed-v1", ns, "dynamics", *b, int(r["l"]), int(r["d"])))
        return tuple(map(str, esperado)) == (str(r["graph_seed"]), str(r["initial_state_seed"]), str(r["dynamics_seed"]))
    return contar(filas, prueba) if filas else "omitido: no hay desenlaces"


print("3c. segunda campaña, ternas de bloque:", bloques(SATURACION, NS_SATURACION))
print("3d. tercera campaña, ternas de bloque:", bloques(NOMINACION, NS_NOMINACION))
EPISODIO = {"observation_seed": "observation", "rank_egos_seed": "rank_egos", "rank_nominees_seed": "rank_nominees",
            "degree_tie_seed": "tie_degree", "fill_seed": "fill", "population_random_seed": "population_random"}
episodios = []
for f in archivos(NOMINACION, "graph_*/observation_episodes.parquet"):
    episodios += pq.read_table(f, columns=["profile_id", "N", "g", "l", "episode", *EPISODIO]).to_pandas() \
                   .drop_duplicates().to_dict("records")
if episodios:
    print("3e. tercera campaña, sextetas de episodio:", contar(episodios, lambda r: all(
        str(semilla("campaign-v3-seed-v1", NS_NOMINACION, dom, r["profile_id"], int(r["N"]), int(r["g"]),
                    int(r["l"]), int(r["episode"]))) == str(r[c]) for c, dom in EPISODIO.items())))
else:
    print("3e. omitido: no hay episodios de observación de la tercera campaña")

# 4. Cadena de huellas de la tercera campaña.
print("4a. protocolo publicado en datos/nominacion:", sha(TABLAS / "nominacion/protocolo_analisis.json") == PROTOCOLO)
D = CODIGO / "designs/saturation_v3_nominacion"
if D.is_dir():
    spec, mani = open(D / "campaign.json").read(), open(D / "manifiesto.json").read()
    print("4b. huellas de protocolo, especificación y manifiesto:",
          (sha(D / "protocolo_analisis.json"), sha(D / "campaign.json"), sha(D / "manifiesto.json"))
          == (PROTOCOLO, ESPECIFICACION, MANIFIESTO),
          "| protocolo en especificación", PROTOCOLO in spec, "y en manifiesto", PROTOCOLO in mani,
          "| especificación en manifiesto", ESPECIFICACION in mani)
    sello = subprocess.run(["shasum", "-a", "256", "-c", "sello_preproduccion.sha256"], cwd=D,
                           capture_output=True, text=True)
    print("4c. sello de preproducción:", sello.stdout.count(": OK"), "archivos OK, código", sello.returncode)
else:
    print("4b-c. omitido: falta el diseño de producción en", D)
sellos = archivos(NOMINACION, "graph_*/COMPLETE.json")
if sellos:
    ids = {tuple(json.load(open(f))["publication_identity"][k] for k in ("phase", "spec_sha256", "manifest_sha256"))
           for f in sellos}
    print(f"4d. identidades en los {len(sellos)} sellos de grafo:", ids == {("production", ESPECIFICACION, MANIFIESTO)})
else:
    print("4d. omitido: no hay sellos de grafo (COMPLETE.json) en", NOMINACION)
