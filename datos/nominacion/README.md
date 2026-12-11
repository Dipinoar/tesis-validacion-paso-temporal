# Campaña de nominación

En 960 grafos sintéticos se compararon las políticas de protección temporal. Los 30 estratos combinan tres familias de grado, dos niveles de mezcla entre comunidades y cinco tamaños de población. Por grafo se hicieron dos observaciones y dos réplicas dinámicas de cada observación. Las cuatro realizaciones se emparejaron entre políticas. El [protocolo de análisis](protocolo_analisis.json) documenta los contrastes y el margen de un cruce entre comunidades por mil nodos.

## Datos individuales

Los siete ZIP de producción conservan el contenido binario de los Parquet originales. Cada uno contiene una tabla para los 960 grafos con rutas relativas `grafo/tabla.parquet`. Se puede usar el mismo identificador de grafo entre archivos. El [inventario de Parquet](originales.csv) consigna el paquete, la ruta, las filas, los bytes y la huella SHA-256 de cada archivo. El [inventario de ZIP](paquetes.csv) permite verificar la descarga completa. Cada ZIP incluye su propio inventario.

| Tabla | Unidad | Filas de producción |
| --- | --- | ---: |
| [scenarios](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/download/datos-tesis-1/nominacion-scenarios.zip) | Configuración del escenario por grafo | 960 |
| [networks](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/download/datos-tesis-1/nominacion-networks.zip) | Propiedades de la red realizada | 960 |
| [observation_episodes](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/download/datos-tesis-1/nominacion-observation-episodes.zip) | Observación por episodio y cuota de entrevista | 345.600 |
| [selection_episodes](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/download/datos-tesis-1/nominacion-selection-episodes.zip) | Selección por episodio y brazo | 15.436.800 |
| [nomination_pair_episodes](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/download/datos-tesis-1/nominacion-nomination-pair-episodes.zip) | Comparación de los conjuntos seleccionados por las dos reglas | 2.361.600 |
| [outcomes](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/download/datos-tesis-1/nominacion-outcomes.zip) | Desenlace final por grafo, observación, réplica y brazo | 1.032.960 |
| [landmarks](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/download/datos-tesis-1/nominacion-landmarks.zip) | Los 21 hitos de cada desenlace lógico | 21.692.160 |

En `outcomes`, un contador de cruces se convierte en carga por mil mediante `1000 * intercommunity_infections / N`. Un brazo puede reutilizar una trayectoria del mismo bloque si coincide el plan de protección. El catálogo contiene 862.914 trayectorias simuladas físicamente. Los hitos de un brazo también pertenecen a una sola trayectoria. En las estimaciones, la unidad de replicación independiente dentro de cada estrato es el grafo. Los registros publicados son de redes simuladas. La unidad mínima de exportación varía entre tablas, como indica el cuadro.

El [piloto de selección](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/download/datos-tesis-1/nominacion-piloto-seleccion.zip) contiene 300 Parquet de cinco tipos para 60 de los mismos grafos. En esta fase se examinaron los candidatos, las asignaciones y el relleno. Las ejecuciones dinámicas de esos grafos se contabilizan en el catálogo productivo. En el inventario, `fase` distingue `piloto` y `produccion`.

## Tablas del manuscrito

| Resultado | Datos de análisis |
| --- | --- |
| Cuadro 6.2, contrastes por cobertura, mapa de decisiones y apéndice A | [123 intervalos con precisión completa](tablas/intervalos_123.csv), [clasificación por celda y margen](tablas/clasificacion_celdas.csv), [inversión entre coberturas](tablas/inversion_entre_coberturas.csv) |
| Cargas frente al sorteo y proporción de grafos con diferencias mayores que el margen | [Medias de las políticas](tablas/politicas_por_celda.csv), [contrastes individuales de los 960 grafos en las 41 celdas](tablas/contrastes_por_grafo.parquet) |
| Selección, menciones y solapamiento de los protegidos | [Selección pareada](tablas/seleccion_pareada.csv), [conteos de selección](tablas/conteos_seleccion.csv), [estadísticas de las menciones](tablas/menciones.csv) |
| Heterogeneidad, pesos y descomposición en volumen y fracción intercomunitaria | [Catálogo completo](tablas/catalogo.csv), [familias](tablas/familia.csv), [niveles de mezcla](tablas/mezcla.csv), [familias por mezcla](tablas/familia_mezcla.csv), [sensibilidad a los pesos](tablas/pesos.csv) |
| Evolución a lo largo de la simulación | [Cruces por hito de nominación](tablas/trayectorias_r4.csv), [fracción activa de las tres campañas](tablas/matriz_temporal_campanas.csv) |

Las cuotas `m_ppm` y `q_ppm` son entrevistas y cupos por millón de habitantes y episodio. Por ejemplo, 100.000 y 75.000 corresponden a 10 % y 7,5 %. D representa grado observado, K nominación con sustitución, U nominación de una sola mención y P sorteo poblacional. Los contrastes son η = U − K, a_K = D − K y a_U = D − U, expresados en cruces por mil nodos. Una diferencia negativa favorece al primer brazo de la resta.

El [inventario de tablas de análisis](inventario_tablas.csv) incluye las filas y huellas de las 21 tablas CSV y el Parquet con los contrastes por grafo. Los recuentos y comprobaciones se pueden consultar en el [cierre de producción](control/cierre_produccion.json), la [auditoría de los hitos](control/auditoria_hitos.json) y el [cálculo independiente de los intervalos](control/calculos_independientes.json).
