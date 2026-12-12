"""Carpetas de entrada y salida de los programas de verificación.

Las tablas se leen de la carpeta datos/ de este repositorio. Los registros de simulación se descargan de la
versión datos-tesis-1 y se descomprimen conservando sus rutas internas (véase README.md). Por omisión se buscan
junto a este repositorio, con la disposición de las copias locales del autor; cada carpeta puede cambiarse
con una variable de entorno.
"""
import os
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
RAIZ = Path(os.environ.get("TESIS_RAIZ", REPO.parent))


def _carpeta(variable, defecto):
    return Path(os.environ.get(variable, defecto))


TABLAS = REPO / "datos"
EXPLORACION = _carpeta("TESIS_EXPLORACION", RAIZ / "analisis_campana_v2" / "datos")         # shard-*-of-128/
SATURACION = _carpeta("TESIS_SATURACION", RAIZ / "analisis_campana_v3" / "datos")           # graph_*/
NOMINACION = _carpeta("TESIS_NOMINACION", RAIZ / "analisis_campana_nominacion" / "datos")   # graph_*/
# Código y registros de producción (no públicos); solo los usa semillas_rng_verificar.py, que omite lo que falte.
CODIGO = _carpeta("TESIS_CODIGO", RAIZ / "experimentos_frontera_cpp_campana_v2_linux" / "campaign_v2")

SALIDAS = _carpeta("TESIS_SALIDAS", Path(__file__).resolve().parent / "salidas")
INTERMEDIOS = SALIDAS / "intermedios"
DERIVADOS = SALIDAS / "derivados"
FIGURAS = _carpeta("TESIS_FIGURAS", SALIDAS / "figuras")
VISTAS = SALIDAS / "vistas"
for _c in (INTERMEDIOS, DERIVADOS, FIGURAS, VISTAS):
    _c.mkdir(parents=True, exist_ok=True)
