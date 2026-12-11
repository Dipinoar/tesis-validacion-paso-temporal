# Refinamiento temporal de la campaña de nominación

Se repitieron brazos de la campaña de nominación en 120 de sus grafos. Se eligieron cuatro grafos en cada uno de los 30 estratos de perfil y tamaño. Las tres mallas comparten el horizonte 200, los grafos, los planes de protección y las semillas de cada bloque. El [protocolo](protocolo.json) fija ocho contrastes en cada una de las dos mallas refinadas y una familia de 16 intervalos con cobertura simultánea nominal del 95 %.

## Datos individuales

| Paso | Contenido del ZIP | Descarga |
| --- | --- | --- |
| 0,025 | Dos archivos consolidados de referencia, con 4.800 desenlaces históricos y 100.800 hitos de la campaña de nominación | [Malla histórica](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/download/datos-tesis-1/refinamiento-historica.zip) |
| 0,0125 | Siete Parquet por cada uno de los 120 grafos | [Primera malla refinada](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/download/datos-tesis-1/refinamiento-medium.zip) |
| 0,00625 | Siete Parquet por cada uno de los 120 grafos | [Segunda malla refinada](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/download/datos-tesis-1/refinamiento-fine.zip) |

Cada malla refinada reúne 4.800 desenlaces lógicos y 100.800 hitos. Los nombres de las tablas son `scenarios`, `networks`, `observation_episodes`, `selection_episodes`, `nomination_pair_episodes`, `outcomes` y `landmarks`. Los originales de `nomination_pair_episodes` contienen cero filas porque el refinamiento conservó los planes de selección históricos y esta ejecución no generó comparaciones de pares en esa tabla. Las otras tablas registran las observaciones, asignaciones, desenlaces y seguimientos previstos. Para recuperar las tablas del paso histórico por separado para cada grafo, se pueden consultar los paquetes de la [campaña de nominación](../nominacion/).

El [inventario de los Parquet](originales.csv) da el paquete, la ruta interna, las filas, los bytes y la huella SHA-256 de cada archivo. El [inventario de ZIP](paquetes.csv) da la huella de cada descarga completa. Los paquetes conservan el contenido binario de los Parquet y contienen su inventario. El [diseño](control/diseno.json) identifica los 120 grafos y los brazos. El [cierre de las mallas refinadas](control/cierre_produccion.json) consigna los recuentos efectivos.

## Cuadro 6.3 y cálculo de los contrastes

La [tabla de desenlaces pareados](tablas/desenlaces_pareados.csv) contiene las 14.400 filas de los tres pasos y los campos necesarios para reconstruir los contrastes. Cada fila identifica un grafo, una observación, una réplica dinámica, un brazo y un paso. La tasa acumulada se calcula como `1000 * intercommunity_infections / N`. En el sorteo poblacional se deja vacía la cuota de entrevista `m_ppm`.

Los [24 contrastes por malla](tablas/contrastes_por_malla.csv) reproducen el cuadro 6.3 con precisión completa. D representa grado observado, K nominación con sustitución, U nominación de una sola mención y P sorteo poblacional. A igual cobertura, se calcula la carga del primer brazo menos la del segundo en el bloque, y se promedian los cuatro pares dentro de cada grafo. Cada estrato recibe un peso de 1/30. Las 16 filas de los pasos refinados contienen el error estándar, los grados de libertad de Welch–Satterthwaite y los límites simultáneos tras el ajuste de Bonferroni. Para los ocho contrastes históricos se informa la media descriptiva y se dejan vacíos los campos de inferencia. La última columna resta la estimación histórica en los mismos 120 grafos.

El [inventario de tablas de análisis](inventario_tablas.csv) permite verificar los dos archivos CSV.
