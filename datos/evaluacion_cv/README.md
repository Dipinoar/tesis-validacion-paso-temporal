# Evaluación prospectiva del coeficiente de variación inicial

Con entrevistas al 10 % y protección al 7,5 %, la regla produjo en promedio **4,75 cruces por mil más que el grado fijo y 7,91 menos que la nominación fija**. No se demostró superioridad frente a ambas políticas. El resultado se refiere al catálogo de redes simuladas del capítulo 7.

## Reproducir los resultados

Desde la raíz del repositorio, con Python 3.12, ejecuta los siguientes comandos. Los datos necesarios ya están en el repositorio.

```sh
python3.12 -m venv .venv
.venv/bin/python -m pip install -r verificacion/requirements.txt
.venv/bin/python -B verificacion/comprobar_adicionales.py
```

El [programa de comprobación](../../verificacion/comprobar_adicionales.py) ejecuta el [análisis original](../../verificacion/analysis_cv.py) y coteja las cifras y las cuatro huellas SHA-256 con [primario.json](primario.json). Genera `por_grafo.csv`, `subgrupos.csv` y `primario.json` en `verificacion/salidas/evaluacion_cv/`. Las filas de `subgrupos.csv` con `grupo=objetivo` permiten reconstruir la figura 7.1. La proporción de elecciones de nominación es uno menos `proporcion_D`.

## Diseño y prueba prevista

El [diseño](diseno_180_estratos.csv) cruza nueve niveles objetivo de CV, dos familias, dos mezclas entre comunidades y cinco tamaños de red. Cada estrato aporta ocho grafos independientes. El [manifiesto](validation.json) conserva los identificadores, las semillas y la regla de decisión. Los [contadores](validation-summary.json) incluyen 2.880 muestras iniciales y 11.520 desenlaces en 1.440 grafos nuevos. Se excluyeron el piloto de calibración y el control histórico.

La elección usa el CV **observado** en la primera muestra. Si es menor o igual a 0,40 se elige el grado (D). En otro caso se elige la nominación con sustitución (K). La regla (R) mantiene esa política durante 30 episodios. Cada muestra aporta dos réplicas dinámicas pareadas. Para calcular la carga de R se toma el desenlace del brazo elegido antes de la difusión.

La ganancia es la carga de la política fija menos la de R, en cruces entre comunidades por mil nodos. Se promedian las cuatro diferencias de cada grafo, luego los grafos de cada estrato y finalmente los 180 estratos con igual peso. La superioridad conjunta exigía dos límites inferiores unilaterales del 97,5 % positivos, con ajuste de Bonferroni y aproximación de Welch–Satterthwaite.

| Contraste | Media | Error estándar | Límite inferior |
| --- | ---: | ---: | ---: |
| D − R | −4,746 | 0,059 | −4,863 |
| K − R | 7,910 | 0,061 | 7,790 |

El protocolo íntegro se conserva en el suplemento de la tesis. El campo `protocol_sha256` del manifiesto identifica esa versión. La publicación en GitHub es posterior a la ejecución.

## Comprobaciones complementarias

El programa informa la calibración del CV por nivel y el aporte de los cuatro niveles por encima de 0,40 al exceso medio frente a D (82,1 %). También calcula los intervalos bilaterales posteriores del apéndice C. Para la sensibilidad de nominación, reutiliza el [inventario del piloto de selección](../nominacion/originales.csv) y los [contrastes por grafo](../nominacion/tablas/contrastes_por_grafo.parquet). Al excluir los 60 grafos del piloto, la diferencia entre primera mención y sustitución fue −0,049 con intervalo [−0,128, 0,031].
