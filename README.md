# Datos de la tesis sobre protección temporal en redes

Material complementario de *Focalización de la protección temporal con información local. Cuándo conviene el grado observado y cuándo la nominación de contactos en redes dirigidas con comunidades*, tesis de Magíster en Estadística de Diego Pino. Las redes, los participantes y los episodios provienen de simulaciones.

## Resultados y datos

| Pregunta | Material | Desenlaces |
| --- | --- | ---: |
| ¿Cómo influyen las coberturas y el escenario de red? | [Exploración y contrastes de dosis](datos/exploracion/) | 665.600 |
| ¿Cuánto cambia el resultado al variar los cupos por entrevista? | [Saturación en 960 grafos](datos/saturacion/) | 718.080 |
| ¿Qué pasa cuando se repiten los nombres? | [Nominación y 123 intervalos en 41 combinaciones](datos/nominacion/) | 1.032.960 |
| ¿Sirve el corte de 0,40 del coeficiente de variación (CV)? | [Evaluación inicial en 1.440 grafos](datos/evaluacion_cv/) | 11.520 |
| ¿Ayuda combinar el CV y la media inicial de vecinos a cuota fija? | [Desarrollo y reserva independiente](datos/ampliacion_cv/) | 27.200 |
| ¿Qué aportan la información inicial (F), la conectividad (G) y la prioridad a personas nuevas (T)? | [Regla para 15 combinaciones y tres contrastes confirmatorios](datos/fgt/) | 124.800 |
| ¿Mejora la elección al incorporar los grados iniciales cuando cambian las cuotas? | [Ecuación continua en 16 combinaciones nuevas](datos/continua/) | 76.800 |
| **Subtotal de estudio** | | **2.656.960** |
| ¿Cuánto influye el paso temporal en la comparación de las políticas de nominación? | [Refinamiento en 120 grafos](datos/refinamiento/) | 9.600 |
| ¿Qué cambia al reducir el paso a la mitad en dos combinaciones de referencia? | [Diagnóstico temporal en 24 redes](datos/diagnostico_temporal/) | 144 |
| ¿Se mantienen el contraste de conectividad y la mejora del error de predicción? | [Equivalencia numérica de G y M](datos/estabilidad_gm/) | 75.200 |
| **Total con refinamientos** | | **2.741.904** |

Los análisis conservan el emparejamiento de los desenlaces que comparten red y entrevista inicial. El total cuenta una sola vez el piloto de F, G y T y las trayectorias originales reutilizadas en los refinamientos. La [validación preliminar del paso temporal](datos/validacion/) y los controles técnicos se contabilizan aparte.

En 2.400 redes nuevas, añadir la media y la dispersión de los grados a la información de cuotas evitó en promedio **0,347 cruces entre comunidades por mil nodos** y redujo el error absoluto de predicción en **1,037** en la misma unidad. El 90,2 % del ahorro se concentró en las combinaciones con una saturación del 77,5 %. Al reducir el paso temporal de 0,025 a 0,0125, los cambios medios de G y M quedaron dentro de los márgenes previstos. Esta prueba de equivalencia se refiere a los dos promedios.

## Reproducir los análisis con información inicial

La [prueba del corte inicial](datos/evaluacion_cv/) usa Python. Para los análisis siguientes basta R base (probados con R 4.5.1). Desde la raíz del repositorio, ejecuta

```sh
Rscript --vanilla verificacion/ampliacion_cv.R
Rscript --vanilla verificacion/fgt/comprobar.R
Rscript --vanilla verificacion/diagnostico_temporal.R
Rscript --vanilla verificacion/robustez.R
```

El último comando verifica la ecuación continua y la equivalencia de G y M antes de reproducir los análisis exploratorios. Para evaluar una combinación concreta, consulta la [regla para las 15 combinaciones de desarrollo](datos/fgt/#regla-de-decisión) o la [ecuación continua](datos/continua/#ecuación-y-ejemplo).

## Descargar

[Descargar el repositorio actual (ZIP)](https://github.com/Dipinoar/tesis-validacion-paso-temporal/archive/refs/heads/main.zip). Incluye los datos necesarios para los cuatro comandos anteriores. La [versión histórica datos-tesis-1](https://github.com/Dipinoar/tesis-validacion-paso-temporal/archive/refs/tags/datos-tesis-1.zip) conserva las tres primeras campañas y el refinamiento.

Los registros de las tres primeras campañas y del refinamiento se distribuyen en 13 paquetes ZIP que conservan los 14.974 Parquet originales (6,27 GB antes de empaquetarlos). [Descargar los paquetes de simulación](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/tag/datos-tesis-1) · [Consultar tamaños y huellas de los paquetes](descargas.csv)

Para descargar todos los ZIP de simulación con GitHub CLI y comprobar su integridad en macOS o Linux, ejecuta

```sh
gh release download datos-tesis-1 --repo Dipinoar/tesis-validacion-paso-temporal --pattern '*.zip' --dir paquetes
gh release download datos-tesis-1 --repo Dipinoar/tesis-validacion-paso-temporal --pattern SHA256SUMS --dir paquetes
(cd paquetes && shasum -a 256 -c SHA256SUMS)
```

## Verificación independiente de los primeros conjuntos

La carpeta [verificacion](verificacion/) contiene los programas que recalculan los resultados de exploración, saturación y nominación y comprueban las semillas y el generador de números aleatorios. Las referencias a capítulos y figuras en los archivos históricos conservan la numeración de la versión en que se documentó cada análisis.
