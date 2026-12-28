# Verificación independiente

Los programas de los capítulos 4 a 6 recalculan los resultados desde los registros crudos y
comprueban sus semillas, su generador de números aleatorios y la cadena de huellas del protocolo de la tercera
campaña (apéndice C). Se escribieron en la revisión de diciembre de 2026, sin reutilizar los programas de
análisis originales. No modifican los datos y escriben sus resultados en `verificacion/salidas/`, que git ignora.

## Información inicial y estabilidad numérica

La [ampliación del CV](../datos/ampliacion_cv/) y [F, G y T](../datos/fgt/) se reproducen con R base. Cada carpeta documenta el comando, las unidades y la regla utilizada.

Para los análisis posteriores, desde la raíz del repositorio y con R 4.5 o posterior, ejecuta

```sh
Rscript --vanilla verificacion/diagnostico_temporal.R
Rscript --vanilla verificacion/robustez.R
```

El primer programa verifica los 144 pares del [diagnóstico temporal](../datos/diagnostico_temporal/). El segundo ejecuta los verificadores de la [ecuación continua](continua/comprobar.R) y de la [equivalencia de G y M](estabilidad_gm/comprobar.R). Después reproduce los análisis exploratorios por perfil de red y saturación, la calibración y la sensibilidad al paso temporal. Los programas muestran los resultados en consola y se detienen si las comprobaciones fallan.

La [validación de la mezcla](../datos/mu/) se verifica con `Rscript --vanilla verificacion/mu/comprobar.R`. Usa las 57.600 trayectorias de ese estudio y los coeficientes registrados de la ecuación continua.

Para la [pregunta sobre contactos externos](../datos/encuesta/), ejecuta `Rscript --vanilla verificacion/encuesta/comprobar.R`. El programa reconstruye la referencia de cuotas y grados en las dos reservas, comprueba que sus redes sean distintas y reproduce la potencia y los intervalos de la tabla 4.4. La [guía de reproducción](../datos/encuesta/#reproducción) incluye un segundo cálculo en Python y los pasos opcionales para volver a simular las respuestas.

## Análisis complementarios

Los siguientes programas son exploratorios. Se ejecutan desde la raíz con R base 4.5 o posterior. Los datos ya están en el repositorio. Cada comando reconstruye sus resultados en memoria.

| Comando | Resultado |
| --- | --- |
| `Rscript --vanilla verificacion/descriptivos.R` | [Actividad y carga en el tiempo, estructura y distribución de vecinos](../datos/descriptivos/). |
| `Rscript --vanilla verificacion/oraculo.R` | Valor de las cuotas y de la primera muestra frente a la mejor política fija y al oráculo por muestra. Se intercambian las dos realizaciones para separar elección y evaluación. |
| `Rscript --vanilla verificacion/renovacion.R` | Cambio de T entre el 80 % y el 90 % de saturación con 10 % de entrevistas. |
| `Rscript --vanilla verificacion/escala.R` | Error absoluto y cuadrático, ahorro por mezcla y cuota y sensibilidad de la corrección. |
| `Rscript --vanilla verificacion/penalizacion.R` | Coeficientes y decisiones al retirar la penalización en las dos regresiones con grados. |

**Oráculo.** Las cuotas recuperaron el 94,0 % y el 89,6 % del margen observado entre elegir siempre por grado y elegir retrospectivamente la menor carga de D y K en cada muestra. En las 16 combinaciones nuevas, la distancia de 0,047 cruces por mil desde la regla con grados hasta el oráculo estima una cota superior del ahorro medio adicional dentro de ese par de políticas. Su límite superior unilateral exploratorio del 97,5 % es 0,053.

**Renovación.** La prueba registrada de T corresponde al 75 % de saturación. El análisis posterior compara redes distintas en 50 estratos comunes a las dos cuotas dentro de cada panel. En la reserva T pasó de −1,924 a +1,033. La nominación mantuvo la menor carga en ambas cuotas. El cambio se refiere al efecto de priorizar personas nuevas sobre la diferencia de carga.

**Escala y elección.** Se promedian primero las decisiones de cada red. Los intervalos t se ajustan por Bonferroni por separado para 16 comparaciones de ahorro por saturación y mezcla, 32 por combinación de cuotas en los dos estudios y 45 por subgrupo marginal de la corrección estimada. Con un 8 % de entrevistas y un 6,2 % de protección, la muestra evitó 2,070 cruces por mil (1,632 a 2,507) y 2,003 (1,551 a 2,455), respectivamente. Los ajustes cubren cada familia de comparaciones y dejan abierta la incertidumbre por la selección posterior de las preguntas.

## Preparación de los análisis anteriores en Python

```sh
python3.12 -m venv .venv
.venv/bin/pip install -r verificacion/requirements.txt
```

Para el **capítulo 7 y los análisis posteriores del apéndice C**, sigue las [instrucciones de evaluación del CV inicial](../datos/evaluacion_cv/). Esa prueba usa el programa original y los datos del repositorio.

## Capítulos 4 a 6

Las tablas se leen de `datos/`. Los registros de simulación se descargan de la versión `datos-tesis-1`
(unos 3,4 GB) y se descomprimen conservando sus rutas internas:

```sh
gh release download datos-tesis-1 --repo Dipinoar/tesis-validacion-paso-temporal --dir paquetes \
  --pattern exploracion-parquet.zip --pattern saturacion-parquet.zip --pattern nominacion-outcomes.zip \
  --pattern nominacion-observation-episodes.zip --pattern nominacion-landmarks.zip
mkdir -p simulacion/exploracion simulacion/saturacion simulacion/nominacion
unzip -q -o paquetes/exploracion-parquet.zip -d simulacion/exploracion
unzip -q -o paquetes/saturacion-parquet.zip -d simulacion/saturacion
for t in outcomes observation-episodes landmarks; do
  unzip -q -o paquetes/nominacion-$t.zip -d simulacion/nominacion
done
export TESIS_EXPLORACION=$PWD/simulacion/exploracion TESIS_SATURACION=$PWD/simulacion/saturacion
export TESIS_NOMINACION=$PWD/simulacion/nominacion
```

Sin esas variables, `rutas.py` busca los registros en las carpetas `analisis_campana_v2/datos`,
`analisis_campana_v3/datos` y `analisis_campana_nominacion/datos` junto a este repositorio.
`TESIS_SALIDAS` y `TESIS_FIGURAS` cambian la carpeta de resultados y la de figuras.

## Orden de ejecución

```sh
for p in c3_cargar c3_verificar c3_descomposicion c3_mecanismo c3_regla_observable c3_varianza_anidada \
         c2_verificar r4_verificar derivados figuras_revision semillas_rng_verificar cuenta_primer_orden; do
  .venv/bin/python verificacion/$p.py
done
```

| Orden | Programa | Qué comprueba o produce | Registros que usa |
| ---: | --- | --- | --- |
| 1 | `c3_cargar.py` | Reúne los 1 032 960 desenlaces de la tercera campaña. | `nominacion-outcomes` |
| 2 | `c3_verificar.py` | Recalcula los 123 intervalos y los compara con `datos/nominacion/tablas/intervalos_123.csv`; celda principal, familias, mezcla, pesos y heterogeneidad. | 1 |
| 3 | `c3_descomposicion.py` | Descomposición de cada contraste en volumen y fracción en las 41 celdas. | 1 |
| 4 | `c3_mecanismo.py` | Grado y puentes verdaderos de entrevistados y nominados por familia y cuota. | `nominacion-observation-episodes` |
| 5 | `c3_regla_observable.py` | Si el coeficiente de variación del grado observado predice el signo de grado menos nominación. | `nominacion-observation-episodes`, 2 |
| 6 | `c3_varianza_anidada.py` | Componentes de varianza entre grafos, observaciones y réplicas en la celda principal. | 2 |
| 7 | `c2_verificar.py` | Cargas y grado menos nominación de la segunda campaña desde sus 718 080 desenlaces. | `saturacion-parquet` |
| 8 | `r4_verificar.py` | Contrastes del refinamiento temporal, sesgo del paso en los niveles y extrapolación de Richardson. | `datos/refinamiento/tablas` |
| 9 | `derivados.py` | Cantidades de los capítulos 4 a 6 que no figuran en `datos/`, por ejemplo la regla del coeficiente de variación, la cobertura equivalente y los componentes de varianza. | los cinco paquetes, 1, 2 y 4 |
| 10 | `figuras_revision.py` | Las 17 figuras de los capítulos 4 a 6 y del apéndice C, en PDF. | 9 |
| 11 | `semillas_rng_verificar.py` | Vector de referencia de Philox4x32-10, semillas de las tres campañas y cadena de huellas del protocolo. | los cinco paquetes salvo `nominacion-landmarks` |
| 12 | `cuenta_primer_orden.py` | Proporción de puentes de los protegidos y cuenta de primer orden del cambio de orden entre grado y nominación (secciones 4.7, 6.4 y 6.4.1). | `exploracion-parquet`, `nominacion-observation-episodes`, 9 |

Con las versiones de `requirements.txt`, los 123 intervalos recalculados difieren de `intervalos_123.csv` en
menos de 7 × 10⁻¹² en sus límites, y todas las semillas coinciden con las registradas.

Las partes 2 y 4b a 4d de `semillas_rng_verificar.py` necesitan la configuración, el diseño y los sellos de
producción, que no están en este repositorio (`TESIS_CODIGO`); si faltan, el programa las omite y lo indica.
Las figuras usan Arial; si la fuente no está instalada, matplotlib usa otra y lo advierte.
