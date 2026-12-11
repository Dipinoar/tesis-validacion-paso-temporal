# Validación del paso temporal

Material complementario de la tesis *Focalización de la protección temporal con información local en redes sociales modulares dirigidas*. Documenta la comprobación del 19 de octubre de 2026, en la que se eligió un paso temporal de **0,025** para el simulador.

## Diseño y resultado

Se evaluaron cinco pasos temporales en cuatro casos sintéticos que combinan los modelos SISA y SIRA con transmisión por frecuencia o por densidad. Para cada caso se usaron 20.000 redes de 2.048 nodos. Se compararon un control y una intervención aleatoria al 1 %. En total se completaron 400.000 ejecuciones del motor y se obtuvieron 800.000 resultados de brazo.

La regla exigía comparar cada paso candidato con el inmediatamente más fino y con la referencia de 0,00625. Para seleccionar un paso debían cumplirse los criterios de equivalencia y precisión en ese nivel y en los niveles más finos exigidos por el protocolo. Los pasos 0,0125 y 0,025 cumplieron la regla. Los pasos 0,05 y 0,1 la incumplieron.

Por ejemplo, en SISA con transmisión por frecuencia, la diferencia media de transmisiones **totales** por mil nodos entre el paso 0,025 y la referencia fue de −3,33 en el control y de −3,27 con la intervención aleatoria. El margen predefinido para esta medida era de 10 transmisiones totales por mil. La tesis evalúa por separado la sensibilidad de las transmisiones *entre comunidades*.

## Cómo consultar los archivos

- Los cinco pasos, las tolerancias, la semilla y el diseño de los casos están en el [protocolo estadístico](../../protocolo.json).
- La decisión para cada paso está en `analysis.candidatePass`. Las 256 comparaciones y las 160 celdas agregadas están en `analysis.comparisons` y `analysis.aggregates` del [informe de resultados](../../informe.json).

## Datos descargables

| Archivo | Unidad de observación | Contenido |
| --- | --- | --- |
| [Medias (CSV)](medias.csv) | Caso, brazo, indicador y paso temporal | 160 filas con la media, la varianza y el error estándar. |
| [Comparaciones (CSV)](comparaciones.csv) | Caso, brazo, indicador y par de pasos | 256 filas con la diferencia, el margen y la decisión. |
| [Estadísticos por bloque (ZIP)](bloques.zip) | 250 redes de un mismo caso por archivo | 320 archivos JSON con recuentos, sumas y sumas de cuadrados, tanto de las medidas como de las diferencias pareadas. |

Los CSV conservan los nombres de campo y los valores del informe. En las comparaciones, `meanDifference` representa el paso candidato menos su comparador. Para las transmisiones acumuladas, la media se expresa por nodo. Al multiplicarla por 1.000 se obtiene la unidad usada en la tesis.

El procesamiento de esta validación conservó los estadísticos suficientes por bloque. Con ellos se verificaron las medias y varianzas de las 160 celdas y las 256 comparaciones. El informe definitivo registra 800.000 resultados de brazo procesados y no conserva una fila individual por resultado.

## Correspondencia con los archivos originales

El protocolo público contiene el objeto `protocol` completo del registro original. Su huella SHA-256, calculada sobre el JSON compacto con claves ordenadas y sin salto de línea final, es `d8d58fdd6e3db4fe68457e9e1a26fb5c43e8e109878a94886a66f0b282ec9195`. El campo `protocolSha256` del informe identifica ese mismo diseño.

La versión pública del informe conserva íntegro el bloque `analysis`, los conteos de ejecución y la decisión final. Se omitieron metadatos operativos, entre ellos las rutas locales del equipo. Los dos archivos originales que dieron lugar a este suplemento se identifican por sus huellas SHA-256.

| Archivo original | SHA-256 del archivo original |
| --- | --- |
| `dt-confirmatory/protocol.lock.json` | `d8707ff50fd3b51abcb4060ea3badf7fe833159737078f5c78376055151b4055` |
| `dt-confirmatory-streaming/dt-verification-report.streaming.json` | `bf0a88389839072e664363c4910e9267ecbe04b55b0de110348c165185a04615` |
