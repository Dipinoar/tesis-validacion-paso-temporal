# Datos de la tesis sobre protección temporal en redes

Material complementario de *Focalización de la protección temporal con información local. Cuándo conviene el grado observado y cuándo la nominación de contactos en redes dirigidas con comunidades*, tesis de Magíster en Estadística de Diego Pino. Las redes, los participantes y los episodios provienen de simulaciones.

## Resultados y datos

| Pregunta | Material | Desenlaces de estudio |
| --- | --- | ---: |
| ¿Cómo influyen las coberturas y el escenario de red? | [Exploración y contrastes de dosis](datos/exploracion/) | 665.600 |
| ¿Cuánto cambia el resultado al variar los cupos por entrevista? | [Saturación en 960 grafos](datos/saturacion/) | 718.080 |
| ¿Qué pasa cuando se repiten los nombres? | [Nominación y 123 intervalos en 41 combinaciones](datos/nominacion/) | 1.032.960 |
| ¿Sirve el corte de 0,40 del coeficiente de variación (CV)? | [Evaluación inicial en 1.440 grafos](datos/evaluacion_cv/) | 11.520 |
| ¿Ayuda combinar el CV y la media inicial de vecinos a cuota fija? | [Desarrollo y reserva independiente](datos/ampliacion_cv/) | 27.200 |
| ¿Qué aportan la información inicial (F), la conectividad (G) y la prioridad a personas nuevas (T)? | [Regla para 15 combinaciones y tres contrastes confirmatorios](datos/fgt/) | 124.800 |
| **Total** | | **2.580.160** |

Cada desenlace corresponde a una trayectoria de simulación. Varias trayectorias comparten red y entrevista inicial. Los análisis conservan ese emparejamiento. El total incluye el piloto de F, G y T una sola vez. El [refinamiento temporal](datos/refinamiento/) aporta 9.600 desenlaces adicionales en 120 grafos de nominación. La [validación del paso temporal](datos/validacion/) y los controles técnicos se contabilizan aparte.

## Reproducir los análisis con información inicial

La [prueba del corte inicial](datos/evaluacion_cv/) usa Python. Para la [ampliación a cuota fija](datos/ampliacion_cv/) y la [regla con 15 combinaciones de cuotas](datos/fgt/) basta R base. Desde la raíz del repositorio, ejecuta

```sh
Rscript --vanilla verificacion/ampliacion_cv.R
Rscript --vanilla verificacion/fgt/comprobar.R
```

Los programas comprueban los datos, reajustan las reglas con el desarrollo y cotejan los contrastes de las reservas con las tablas publicadas. Para evaluar una combinación concreta, consulta la [ecuación y el ejemplo de uso](datos/fgt/#regla-de-decisión).

## Descargar

[Descargar el repositorio actual (ZIP)](https://github.com/Dipinoar/tesis-validacion-paso-temporal/archive/refs/heads/main.zip). Incluye las tres evaluaciones con información inicial y sus programas. La [versión histórica datos-tesis-1](https://github.com/Dipinoar/tesis-validacion-paso-temporal/archive/refs/tags/datos-tesis-1.zip) conserva las tres primeras campañas y el refinamiento.

Los registros de las tres primeras campañas y del refinamiento se distribuyen en 13 paquetes ZIP que conservan los 14.974 Parquet originales (6,27 GB antes de empaquetarlos). [Descargar los paquetes de simulación](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/tag/datos-tesis-1) · [Consultar tamaños y huellas de los paquetes](descargas.csv)

Para descargar todos los ZIP de simulación con GitHub CLI y comprobar su integridad en macOS o Linux, ejecuta

```sh
gh release download datos-tesis-1 --repo Dipinoar/tesis-validacion-paso-temporal --pattern '*.zip' --dir paquetes
gh release download datos-tesis-1 --repo Dipinoar/tesis-validacion-paso-temporal --pattern SHA256SUMS --dir paquetes
(cd paquetes && shasum -a 256 -c SHA256SUMS)
```

## Verificación independiente de los primeros conjuntos

La carpeta [verificacion](verificacion/) contiene los programas que recalculan los resultados de exploración, saturación y nominación y comprueban las semillas y el generador de números aleatorios. Las referencias a capítulos y figuras en los archivos históricos conservan la numeración de la versión en que se documentó cada análisis.
