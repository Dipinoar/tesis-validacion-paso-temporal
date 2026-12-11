# Campaña de exploración

La primera campaña compara políticas de protección temporal en redes sintéticas dirigidas. Este directorio contiene las tablas de resultados del capítulo 4 y el inventario de sus datos originales. Los CSV usan coma como separador y punto decimal. Cada condición combina un escenario y un tamaño de red. Incluye cuatro grafos y dos trayectorias por grafo.

## Archivos originales

Los 512 archivos Parquet proceden de 128 fragmentos, cada uno con cuatro tablas. El [ZIP de exploración en GitHub](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/download/datos-tesis-1/exploracion-parquet.zip) reúne los 512 Parquet. El [catálogo de descarga](https://storage.googleapis.com/epidemiological-sim-campaign-v2/compartir/index.html) ofrece los archivos individuales y un [ZIP con toda la campaña](https://storage.googleapis.com/epidemiological-sim-campaign-v2/compartir/descargas/campana_v2_completa.zip). El [inventario por archivo](inventario_parquet.csv) indica su ubicación dentro del ZIP de este suplemento, su URL original, el número de filas, los bytes y su huella SHA-256. Los Parquet suman 763.197.775 bytes.

| Tabla | Filas físicas | Unidad de observación |
| --- | ---: | --- |
| `scenarios` | 9.474 | Definición de escenario por fragmento. Hay 512 escenarios distintos al deduplicar por `scenarioId`. |
| `networks` | 10.240 | Tarea de simulación de red. Hay 5.120 grafos distintos, porque frecuencia y densidad comparten topología. |
| `outcomes` | 665.600 | Resultado final de un brazo en una trayectoria de una tarea de red. |
| `landmarks` | 13.977.600 | Estado en uno de los 21 hitos de cada brazo y trayectoria. |

Para unir las tablas, `outcomes.scenario_id` corresponde a `scenarios.scenarioId`. El campo `task_id` identifica la tarea de red. Para seguir un brazo en el tiempo se usan conjuntamente `task_id`, `trajectory_index` y `arm`. Ordenar por `landmark_index` recupera los 21 hitos de esa trayectoria. Los identificadores y las semillas corresponden a simulaciones.

## Resultados del capítulo 4

La carga es el número acumulado de transmisiones entre comunidades por 1.000 nodos hasta el horizonte de cada escenario. Para comparar grado observado y nominación se resta la carga de nominación a la de grado. Un valor positivo favorece a nominación. El grupo principal corresponde a SISA por frecuencia con renovación periódica en el catálogo central. Comprende 96 escenarios, 480 condiciones y 1.920 grafos.

| Tabla | Filas | Uso en el manuscrito |
| --- | ---: | --- |
| [Estructura de las redes](estructura_redes.csv) | 6 | Cuadro 4.1. Resúmenes de grado medio dirigido, número de comunidades y fracción de aristas intercomunitarias para la campaña y el grupo principal. La fracción se expresa de 0 a 1. |
| [Distribución por calendario](distribucion_por_calendario.csv) | 35 | Figura 4.1. Recuento de desenlaces y porcentaje de cada grupo en siete intervalos de carga. El límite inferior se incluye. El último intervalo no tiene límite superior. |
| [Controles por condición](controles_por_condicion.csv) | 2.560 | Sección 4.1.1 y figura 4.3. Carga, pico y prevalencia media de los brazos sin intervención. Cada fila promedia ocho trayectorias. |
| [Carga por dosis](carga_por_dosis.csv) | 7 | Cuadros 4.2 y 4.3, y figura 4.4A. Cargas de las tres políticas, diferencia grado menos nominación, error estándar e intervalos de Monte Carlo por dosis. |
| [Cambios entre dosis consecutivas](cambios_entre_dosis.csv) | 6 | Cuadro 4.3. Cambio emparejado de la diferencia entre políticas en los mismos grafos. El paso de 5 a 10 por ciento desplaza el contraste en 54,76 cruces por 1.000. |
| [Cargas por condición](cargas_por_condicion.csv) | 640 | Figura 4.2B, figura 4.4B y sección 4.3. Medias por condición en 480 combinaciones centrales y 160 de estrés. Las columnas terminadas en `_5` o `_10` corresponden a la cobertura porcentual. Las 471 inversiones centrales y las 48 de estrés se obtienen contando `inversion` dentro de cada catálogo. |
| [Actividad y persistencia](actividad_y_persistencia.csv) | 4 | Cuadro 4.4. Actividad y extinción al 5 y 10 por ciento. Cada fila resume 3.840 trayectorias. La persistencia es el tiempo hasta la extinción, censurado al horizonte y expresado como porcentaje del horizonte de cada trayectoria. |
| [Sensibilidad al calendario y la transmisión](sensibilidad_calendario_y_transmision.csv) | 8 | Secciones 4.3.2 y 4.3.3. Contrastes al 5 y 10 por ciento al cambiar el calendario, la convención de transmisión, el catálogo o la escala de tiempo. |
| [Selección y recursos](seleccion_y_recursos.csv) | 9 | Sección 4.4. Grado total medio de los protegidos y recursos bajo tres políticas al 1, 5 y 10 por ciento. Las entrevistas y los contactos revelados son conteos acumulados por habitante durante todo el seguimiento. |

En las tablas de dosis, los intervalos puntuales son del 95 %. Los simultáneos aproximados del 95 % usan Bonferroni sobre siete contrastes por dosis y seis cambios consecutivos. Ambos describen el error de Monte Carlo del promedio equiponderado de las condiciones fijas. En la tabla por condición, `inversion_al_excluir_cualquier_grafo` exige que grado tenga menor carga al 5 % y nominación al 10 % en las cuatro estimaciones obtenidas al dejar fuera un grafo por turno. Ese criterio se cumple en 459 condiciones centrales.

Las etiquetas originales `core` y `stress` identifican los catálogos central y de estrés. `one_shot_infectious_timescale` indica aplicación única y `renew_each_infectious_timescale`, renovación. `cross1000` se mide en eventos por 1.000 nodos y `cross_rate1000` en eventos por 1.000 nodos y unidad de tiempo. La distribución completa de aristas intercomunitarias de la figura 4.2A se obtiene de `networks.realizedMixing`, contando cada grafo del grupo principal una vez por su huella.
