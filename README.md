# Datos de la tesis sobre protección temporal en redes

Material complementario de *Focalización de la protección temporal con información local en redes sociales modulares dirigidas*, tesis de Magíster en Estadística de Diego Pino. Las redes, los participantes y los episodios provienen de simulaciones.

## Elegir un conjunto

| Conjunto | Qué contiene | Dónde empezar |
| --- | --- | --- |
| Exploración | Escenarios, redes, 665.600 desenlaces y sus hitos. Incluye las tablas de los contrastes de dosis del capítulo 4. | [Datos y tablas de exploración](datos/exploracion/) |
| Saturación | Seis tablas por cada uno de los 960 grafos. Incluye 718.080 desenlaces y las comparaciones del capítulo 5. | [Datos y tablas de saturación](datos/saturacion/) |
| Nominación | Siete tablas por cada uno de los 960 grafos. Incluye 1.032.960 desenlaces, los 123 intervalos del capítulo 6 y el mapa de las 41 combinaciones. El piloto de selección se distribuye por separado. | [Datos y tablas de nominación](datos/nominacion/) |
| Refinamiento temporal | Los 120 grafos de la comprobación de sensibilidad, con sus dos mallas refinadas y la referencia histórica. | [Datos y tablas del refinamiento](datos/refinamiento/) |
| Validación del paso temporal | Protocolo, resultados agregados de las 400.000 ejecuciones de octubre, 256 comparaciones y los estadísticos conservados en 320 bloques. | [Protocolo y datos de validación](datos/validacion/) |

Los conteos de las tres campañas corresponden a desenlaces finales. Cada trayectoria aporta también registros en distintos momentos del seguimiento. El refinamiento reutiliza grafos de nominación. La validación de octubre emplea cuatro casos sintéticos propios.

## Descargar

Las tablas de resultados, el protocolo, el informe de validación y los inventarios se pueden descargar juntos. Cada carpeta explica la unidad de observación y las claves de sus tablas. [Descargar todas las tablas y la validación (ZIP)](https://github.com/Dipinoar/tesis-validacion-paso-temporal/archive/refs/tags/datos-tesis-1.zip)

Los registros de simulación se distribuyen en 13 paquetes ZIP que conservan los 14.974 Parquet originales (6,27 GB antes de empaquetarlos). [Descargar los paquetes de simulación](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/tag/datos-tesis-1) · [Consultar tamaños y huellas de los paquetes](descargas.csv)

Para descargar todos los ZIP de simulación con GitHub CLI y comprobar su integridad en macOS o Linux:

```sh
gh release download datos-tesis-1 --repo Dipinoar/tesis-validacion-paso-temporal --pattern '*.zip' --dir paquetes
gh release download datos-tesis-1 --repo Dipinoar/tesis-validacion-paso-temporal --pattern SHA256SUMS --dir paquetes
(cd paquetes && shasum -a 256 -c SHA256SUMS)
```

## Verificación independiente

La carpeta [verificacion](verificacion/) contiene los programas que recalculan desde estos registros los resultados de los capítulos 4 a 6 y comprueban las semillas y el generador de números aleatorios. Su README indica qué paquetes descargar y en qué orden ejecutarlos.
