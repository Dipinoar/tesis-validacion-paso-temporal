# ¿Cuándo ayuda preguntar por los contactos de otra comunidad?

En la validación independiente, el error absoluto medio (EAM) al predecir la diferencia de carga entre las políticas fue de **2,642 cruces por mil** con cuotas y grados. Un recuento exacto de contactos externos sin conocer la dirección de los vínculos redujo el EAM a **1,663**. La corrección multiplicó la predicción por un factor positivo y conservó las 14.400 elecciones. Las diferencias de EAM miden precisión predictiva. No representan cruces evitados.

## Validación independiente · sección 4.1.4

Cada celda muestra el EAM con la pregunta. Un valor menor que 2,642 indica una mejora frente a la referencia. Las tasas son probabilidades esperadas de clasificar mal una mención. En las asimetrías, la confusión indicada tiene el doble de probabilidad condicional que la inversa.

| Mecanismo de error | 5 % | 10 % | 20 % |
| --- | ---: | ---: | ---: |
| Interno clasificado como externo | 2,898 | 4,846 | 9,043 |
| Externo clasificado como interno | **2,038** | 2,709 | 4,337 |
| Simétrico con correlación de 0,05 | **2,515** | 3,934 | 7,107 |
| Simétrico con correlación de 0,20 | **2,515** | 3,934 | 7,107 |
| Simétrico independiente | **2,515** | 3,934 | 7,107 |

El [protocolo interno](PROTOCOLO.md) definió los [12 contrastes principales](validacion/contrastes.csv) de las primeras cuatro filas. La [adenda](ADENDA.md), [fechada](adenda.json) durante la simulación y antes de consultar los desenlaces, incorporó los tres simétricos independientes como secundarios. No hubo prerregistro público.

La [tabla 4.4 en CSV](validacion/bonferroni_15.csv) contiene la reducción `ganancia = basico − eam` calculada antes de redondear. Los intervalos `li12/ls12` aplican Bonferroni a los doce contrastes principales. Los tres secundarios tienen intervalos individuales `li95/ls95`. El ajuste complementario `li15/ls15` conservó las doce conclusiones principales y los tres intervalos secundarios ajustados excluyeron el cero. Los dos ajustes familiares tienen cobertura nominal del 95 %. Para valores p que redondean a cero, véanse `log10_p` y `log10_p15`.

## Qué datos se reutilizan

- **Exploración.** La [reserva de mezcla](../mu/) aporta las 1.800 redes originales. El gráfico de la lámina 20 usa la [primera exploración simétrica](exploracion/simetrico_inicial.csv), con `grupo=D`, `mezcla=0` y tasas 0, 0,05, 0,10 y 0,20. La [exploración ampliada](exploracion/resumen.csv) usó las mismas redes, otros sorteos de errores y una estimación de la incertidumbre estratificada por mezcla. De ella procede la [potencia planificada](potencia.csv).
- **Validación.** La franja inferior de la lámina 20 muestra las dos asimetrías al 5 % en [otras 1.800 redes](validacion/resumen.csv). El [diseño](validacion/diseno.csv.gz) incluye 600 redes por mezcla, cuatro combinaciones de cuotas y dos muestras por red. Dos políticas y dos réplicas por decisión producen [57.600 trayectorias](validacion/trayectorias.csv.gz). Los 240 controles técnicos quedan fuera del total. Las etiquetas de red se repiten entre fases, pero las semillas y huellas son distintas.

En cada fase, `conteos.csv.gz` registra personas, menciones y contactos externos (`n_D`, `t_D`, `x_D`) del grupo que recibiría protección por grado. Las columnas con sufijo `_todos` incluyen a todos los entrevistados. Cada línea de `histogramas.txt.gz` contiene el número de red, la muestra y la cuota, seguidos de pares de diferencia entre contactos internos y externos y frecuencia de entrevistados. Estos histogramas permiten reproducir la correlación dentro de una persona.

En `medias_decision.csv.gz` cada error con tasa positiva promedia 1.000 repeticiones de medición. Para la inferencia se promedian las ocho diferencias emparejadas de cada red y luego las tres medias de mezcla con peso 1/3. En `resumen.csv`, `mezcla=0` designa el promedio global. Los controles de Monte Carlo están en `verificacion.csv`. Se trata de redes simuladas y mecanismos de error hipotéticos.

## Reproducción

Desde la raíz del repositorio, con R base 4.5 o posterior, el [verificador](../../verificacion/encuesta/comprobar.R) reconstruye las predicciones, calcula los contrastes a partir de las medias por decisión y coteja la potencia con la planificación. El cálculo usa archivos temporales.

```sh
Rscript --vanilla verificacion/encuesta/comprobar.R
```

El [verificador independiente](../../verificacion/encuesta/verificar.py) usa Python con NumPy y SciPy para recalcular las estimaciones, los intervalos y los valores p.

```sh
python3 -B verificacion/encuesta/verificar.py datos/encuesta/validacion datos/encuesta/validacion/bonferroni_15.csv validacion
```

Para volver a simular las respuestas, se puede preparar un directorio nuevo, fuera del repositorio. Estos pasos opcionales usan los conteos publicados y se ejecutan en local. El ejemplo reproduce la validación. Para la exploración ampliada, cambia la variable `fase` a `exploracion`.

```sh
codigo="$PWD/verificacion/encuesta"
trabajo="$(mktemp -d)"
Rscript --vanilla "$codigo/comprobar.R" "$trabajo/encuesta"
fase=validacion
(
  set -e
  cd "$trabajo/encuesta/$fase"
  Rscript --vanilla "$codigo/simular.R" "$fase" independientes
  Rscript --vanilla "$codigo/simular.R" "$fase" correlacionados
  Rscript --vanilla "$codigo/analizar.R" "$fase"
  Rscript --vanilla "$codigo/bonferroni.R" resultados bonferroni_15.csv "$fase"
)
```

Para reproducir solo la primera exploración de la lámina 20, usa su carpeta recién preparada antes de ejecutar la exploración ampliada, pues ambas escriben en `resultados/`.

```sh
(
  set -e
  cd "$trabajo/encuesta/exploracion"
  Rscript --vanilla inicial/contraste.R
  Rscript --vanilla inicial/simular.R
  Rscript --vanilla inicial/analizar.R
)
```
