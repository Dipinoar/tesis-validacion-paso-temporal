# Campaña de saturación

Esta campaña comparó la selección por grado observado y por nominación en redes dirigidas sintéticas. Se simularon 32 grafos en cada una de las 30 combinaciones de perfil y tamaño. Cada grafo aportó dos realizaciones de entrevistas y dos trayectorias por realización. Las políticas de un mismo bloque comparten la red, las entrevistas, la condición inicial y los sorteos de la dinámica.

## Descargar los registros originales

[Descargar los 5.760 archivos Parquet en un ZIP](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/download/datos-tesis-1/saturacion-parquet.zip)

El [inventario de archivos Parquet](originales.csv) enlaza los 5.760 objetos públicos de la corrida `productive-20261120-9ac111dd7c3d-r2`, con 1.964.722.386 bytes en total. Cada fila proporciona la ruta de destino, el tipo de tabla, el número de filas, el tamaño en bytes, el SHA-256 y una URL de descarga directa. Los archivos se organizan en 960 carpetas de grafos simulados. Para verificar una copia, compare su tamaño y su SHA-256 con la misma fila del inventario.

| Tabla | Archivos | Filas totales | Unidad de registro |
|---|---:|---:|---|
| `scenarios` | 960 | 960 | Parámetros del escenario de cada grafo |
| `networks` | 960 | 960 | Características de la red realizada |
| `observation_episodes` | 960 | 345.600 | Episodio de observación y cuota de entrevistas |
| `selection_episodes` | 960 | 10.713.600 | Selección de un brazo en un episodio de observación |
| `outcomes` | 960 | 718.080 | Resultado final por grafo, observación, réplica y brazo |
| `landmarks` | 960 | 15.079.680 | Estado de una trayectoria en uno de los 21 hitos |

Los identificadores corresponden a simulaciones. Los resultados individuales se conservan a nivel de trayectoria y brazo. Los archivos de redes y de episodios registran las características y los recuentos exportados por el simulador.

## Cuadros y figuras de la tesis

| Resultado | Tablas de consulta |
|---|---|
| Cuadro 5.1, carga e inversión por cobertura | [Medias, intervalos y recuentos de grafos](tablas/cuadro_5_1.csv) y [contrastes pareados, incluidos cambios entre dosis](tablas/contraste_pareado_v3.json) |
| Figura 5.1, familias de redes | [Medias, percentiles y conteos por familia](tablas/distribucion_por_familia.csv) |
| Figura 5.2, distribución entre grafos | [Valores por grafo](tablas/promedios_por_grafo.csv) y [márgenes y cuantiles de la inversión](tablas/distribucion_inversion.json) |
| Figura 5.3, orden de selección y conjunto de candidatos | [Descomposición pareada de los cuatro brazos](tablas/descomposicion_pareada.csv) |
| Estabilidad de los planes al ampliar entrevistas | [Comparaciones por familia y estrato](tablas/planes_por_familia_y_estrato.csv) y [recuento del catálogo](tablas/invariancia_planes_conocidos.csv) |
| Cuadro 5.2, volumen y fracción intercomunitaria | [Componentes de la diferencia grado menos conocidos](tablas/cuadro_5_2.csv) y [referencias al proteger al 7,5 %](tablas/referencias_al_7_5.csv) |
| Figura 7.1, porcentaje de nodos activos | [Los 21 hitos para los brazos de la campaña de saturación](tablas/matriz_temporal_saturacion.csv) |

Para consultar las 41 combinaciones de protección y entrevistas se incluyen las [medias por estrato](tablas/medias_por_estrato.csv) y los [contrastes del catálogo](tablas/contrastes_catalogo.csv). El cuadro 5.1 usa intervalos de Monte Carlo simultáneos para la familia de 12 comparaciones especificada en la tesis. En la tabla de las 41 combinaciones, el ajuste abarca las 41 celdas de cada contraste.

Las cargas se expresan en transmisiones acumuladas entre comunidades por 1.000 nodos hasta el horizonte 200. Un valor positivo de grado menos conocidos favorece a conocidos. En los campos `q_ppm` (protección) y `m_ppm` (entrevistas), 10.000 unidades equivalen al 1 % de la población por episodio.
