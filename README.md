# Datos de la tesis sobre protección temporal en redes

Material complementario de *Focalización de la protección temporal con información local. El valor de las cuotas y de la primera muestra al elegir entre grado observado y nominación de contactos*, tesis de Magíster en Estadística de Diego Pino. Las redes, los participantes y los episodios provienen de simulaciones.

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
| ¿Mejora la predicción al estimar la proporción de vínculos entre comunidades? | [Validación de la corrección por mezcla en 1.800 redes](datos/mu/) | 57.600 |
| ¿Cuándo ayuda preguntar cuántos contactos son de otra comunidad? | [Validación del recuento en otras 1.800 redes](datos/encuesta/) | 57.600 |
| **Subtotal de estudio** | | **2.772.160** |
| ¿Cuánto influye el paso temporal en la comparación de las políticas de nominación? | [Refinamiento en 120 grafos](datos/refinamiento/) | 9.600 |
| ¿Qué cambia al reducir el paso a la mitad en dos combinaciones de referencia? | [Diagnóstico temporal en 24 redes](datos/diagnostico_temporal/) | 144 |
| ¿Se mantienen el contraste de conectividad y la mejora del error de predicción? | [Equivalencia numérica de G y M](datos/estabilidad_gm/) | 75.200 |
| **Total con refinamientos** | | **2.857.104** |

Los análisis conservan el emparejamiento de los desenlaces que comparten red y entrevista inicial. El total cuenta una sola vez el piloto de F, G y T y las trayectorias originales reutilizadas en los refinamientos. La [validación preliminar del paso temporal](datos/validacion/) y los controles técnicos se contabilizan aparte.

## Hallazgos principales

- **Elección de política.** En el [panel de 41 combinaciones](datos/nominacion/), proteger a los entrevistados de mayor grado dio menor carga en las 25 con hasta 0,60 cupos por entrevista. Proteger a los contactos nominados dio menor carga en 11 de las 12 con al menos 0,90 cupos por entrevista.
- **Información inicial.** Añadir los grados de la primera muestra a las cuotas evitó 0,320 cruces entre comunidades por mil nodos en 15 combinaciones conocidas y 0,347 en 16 nuevas. La ganancia media de F quedó por debajo del umbral de mejora material de un cruce por mil. En las cuotas nuevas, la reducción media del error absoluto fue de 1,037. La [prueba de estabilidad](datos/estabilidad_gm/) confirmó la equivalencia de los promedios de G y M entre los dos pasos temporales estudiados.
- **Magnitud de la diferencia.** En 1.800 redes independientes se cumplieron las [cinco condiciones de la validación de μ](datos/mu/). Al estimar la mezcla, el error absoluto medio pasó de 2,650 a 1,659 cruces por mil (−37,4 %). El factor positivo conserva la política elegida en las 14.400 decisiones.
- **Contactos de otra comunidad.** En [otras 1.800 redes](datos/encuesta/), disponer del recuento exacto sin dirección redujo el error de predicción de 2,642 a 1,663 cruces por mil. Con un 5 % de errores simétricos independientes el error fue de 2,515. Con un 10 % o un 20 % superó la referencia. Se mantuvieron las 14.400 elecciones. Al ampliar Bonferroni de 12 a [15 contrastes](datos/encuesta/validacion/bonferroni_15.csv) se mantuvieron las doce conclusiones principales.

En un [análisis exploratorio de ambas validaciones](verificacion/escala.R), las cuatro combinaciones con 0,775 cupos por entrevista concentraron el 90,2 % y el 89,7 % del ahorro adicional de la primera muestra. Las comparaciones por cuota, el [oráculo](verificacion/oraculo.R), la [renovación a distintas saturaciones](verificacion/renovacion.R) y los [descriptivos de las redes](datos/descriptivos/) reutilizan los mismos desenlaces.

## Reproducir los análisis con información inicial

La [prueba del corte inicial](datos/evaluacion_cv/) usa Python. Para los análisis siguientes basta R base (probados con R 4.5.1). Desde la raíz del repositorio, ejecuta

```sh
Rscript --vanilla verificacion/ampliacion_cv.R
Rscript --vanilla verificacion/fgt/comprobar.R
Rscript --vanilla verificacion/diagnostico_temporal.R
Rscript --vanilla verificacion/robustez.R
Rscript --vanilla verificacion/mu/comprobar.R
Rscript --vanilla verificacion/encuesta/comprobar.R
```

El cuarto comando verifica la ecuación continua y la equivalencia de G y M. El quinto aplica la corrección por mezcla con los coeficientes originales. El sexto reconstruye las referencias de ambas reservas, verifica la potencia planificada y recalcula los intervalos de la tabla 4.4. La [guía de verificación](verificacion/#análisis-complementarios) describe los análisis posteriores. Para evaluar una combinación concreta, consulta la [regla para las 15 combinaciones de desarrollo](datos/fgt/#regla-de-decisión) o la [ecuación continua](datos/continua/#ecuación-y-ejemplo).

## Descargar

[Descargar el repositorio actual (ZIP)](https://github.com/Dipinoar/tesis-validacion-paso-temporal/archive/refs/heads/main.zip). Incluye los datos necesarios para los seis comandos anteriores. La [versión histórica datos-tesis-1](https://github.com/Dipinoar/tesis-validacion-paso-temporal/archive/refs/tags/datos-tesis-1.zip) conserva las tres primeras campañas y el refinamiento.

Los registros de las tres primeras campañas y del refinamiento se distribuyen en 13 paquetes ZIP que conservan los 14.974 Parquet originales (6,27 GB antes de empaquetarlos). [Descargar los paquetes de simulación](https://github.com/Dipinoar/tesis-validacion-paso-temporal/releases/tag/datos-tesis-1) · [Consultar tamaños y huellas de los paquetes](descargas.csv)

Para descargar todos los ZIP de simulación con GitHub CLI y comprobar su integridad en macOS o Linux, ejecuta

```sh
gh release download datos-tesis-1 --repo Dipinoar/tesis-validacion-paso-temporal --pattern '*.zip' --dir paquetes
gh release download datos-tesis-1 --repo Dipinoar/tesis-validacion-paso-temporal --pattern SHA256SUMS --dir paquetes
(cd paquetes && shasum -a 256 -c SHA256SUMS)
```

## Verificación independiente de los primeros conjuntos

La carpeta [verificacion](verificacion/) contiene los programas que recalculan los resultados de exploración, saturación y nominación y comprueban las semillas y el generador de números aleatorios. Las referencias a capítulos y figuras en los archivos históricos conservan la numeración de la versión en que se documentó cada análisis.
