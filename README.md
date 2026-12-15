# Datos de la tesis sobre protección temporal en redes

Material complementario de *Focalización de la protección temporal con información local. Cuándo conviene el grado observado y cuándo la nominación de contactos en redes dirigidas con comunidades*, tesis de Magíster en Estadística de Diego Pino. Las redes, los participantes y los episodios provienen de simulaciones.

## Elegir un conjunto

| Conjunto | Qué contiene | Dónde empezar |
| --- | --- | --- |
| Exploración | Escenarios, redes, 665.600 desenlaces y sus hitos. Incluye las tablas de los contrastes de dosis del capítulo 4. | [Datos y tablas de exploración](datos/exploracion/) |
| Saturación | Seis tablas por cada uno de los 960 grafos. Incluye 718.080 desenlaces y las comparaciones del capítulo 5. | [Datos y tablas de saturación](datos/saturacion/) |
| Nominación | Siete tablas por cada uno de los 960 grafos. Incluye 1.032.960 desenlaces, los 123 intervalos del capítulo 6 y el mapa de las 41 combinaciones. El piloto de selección se distribuye por separado. | [Datos y tablas de nominación](datos/nominacion/) |
| Evaluación del CV inicial | Dos muestras iniciales y ocho desenlaces por grafo. Los 1.440 grafos nuevos permiten evaluar el corte de 0,40 en el capítulo 7. | [Datos y reproducción del análisis](datos/evaluacion_cv/) |
| Refinamiento temporal | Los 120 grafos de la comprobación de sensibilidad, con sus dos mallas refinadas y la referencia histórica. | [Datos y tablas del refinamiento](datos/refinamiento/) |
| Validación del paso temporal | Protocolo, resultados agregados de las 400.000 ejecuciones de octubre, 256 comparaciones y los estadísticos conservados en 320 bloques. | [Protocolo y datos de validación](datos/validacion/) |

Las cuatro campañas suman 2.428.160 desenlaces finales. El refinamiento y los controles técnicos se contabilizan aparte. El refinamiento reutiliza grafos de nominación. La validación de octubre emplea cuatro casos sintéticos propios.

## Descargar

[Descargar el repositorio actual (ZIP)](https://github.com/Dipinoar/tesis-validacion-paso-temporal/archive/refs/heads/main.zip). Incluye los datos y programas necesarios para reproducir la evaluación del CV inicial. La [versión histórica datos-tesis-1](https://github.com/Dipinoar/tesis-validacion-paso-temporal/archive/refs/tags/datos-tesis-1.zip) conserva las tres primeras campañas y el refinamiento.

Los registros de las tres primeras campañas y del refinamiento se distribuyen en 13 paquetes ZIP que conservan los 14.974 Parquet originales (6,27 GB antes de empaquetarlos). [Descargar los paquetes de simulación](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/tag/datos-tesis-1) · [Consultar tamaños y huellas de los paquetes](descargas.csv)

Para descargar todos los ZIP de simulación con GitHub CLI y comprobar su integridad en macOS o Linux:

```sh
gh release download datos-tesis-1 --repo Dipinoar/tesis-validacion-paso-temporal --pattern '*.zip' --dir paquetes
gh release download datos-tesis-1 --repo Dipinoar/tesis-validacion-paso-temporal --pattern SHA256SUMS --dir paquetes
(cd paquetes && shasum -a 256 -c SHA256SUMS)
```

## Verificación independiente

La carpeta [verificacion](verificacion/) contiene los programas que recalculan desde estos registros los resultados de los capítulos 4 a 6 y comprueban las semillas y el generador de números aleatorios. Su README indica qué paquetes descargar y en qué orden ejecutarlos.
