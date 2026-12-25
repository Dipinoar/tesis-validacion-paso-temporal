# Estabilidad numérica de G y M

Al reducir el paso temporal de 0,025 a 0,0125, **ambos cambios medios quedaron dentro de los márgenes de equivalencia** fijados en el [plan de análisis](plan.md). La unidad es un cruce entre comunidades por mil nodos. El cambio se calcula restando el valor original al de la malla fina.

| Contraste | Paso 0,025 | Paso 0,0125 | Cambio | IC individual del 90 % para el cambio | Margen |
| --- | ---: | ---: | ---: | ---: | ---: |
| G · Variación de la ventaja de K al pasar de grado 8 a 16 | 11,42289 | 11,42985 | +0,00695 | −0,22939 a +0,24330 | ±1,00 |
| M · Reducción del error absoluto al incorporar los grados de la primera muestra | 1,04265 | 1,03069 | −0,01196 | −0,03973 a +0,01581 | ±0,10 |

Los [contrastes](contrastes.csv) y el [resultado conjunto](resumen.csv) conservan las cifras del análisis original. El valor p conjunto fue 4,05 × 10⁻⁷. La conclusión se limita a los dos promedios y los dos pasos comparados. Quedan abiertas la estabilidad de cada decisión y la convergencia al tiempo continuo.

## Datos y reproducción

La [malla fina](fino.csv.gz) aporta **75.200 trayectorias nuevas**. Las 75.200 referencias se recuperan por identificador de red de dos estudios anteriores. Se utilizan los 500 bloques Z de la [reserva](../fgt/reserva.csv.gz) para G y 2.100 de las 2.400 redes de la [validación continua](../continua/continua.csv.gz) para M. Por eso los promedios al paso original difieren de los de los catálogos completos.

Cada fila identifica la red (`grafo`), la cuota de entrevista (`m_ppm`), la secuencia de entrevistas (`l`), la realización dinámica (`d`) y la política (`brazo`). La columna `Y` contiene la carga acumulada. Se conservan las mismas [definiciones de cuotas](../fgt/README.md) y los [coeficientes de predicción](../continua/coeficientes.csv) en ambas mallas.

Desde la raíz del repositorio, con R base 4.5 o posterior, ejecuta

```sh
Rscript --vanilla verificacion/estabilidad_gm/comprobar.R
```

El [programa](../../verificacion/estabilidad_gm/comprobar.R) comprueba las huellas SHA-256 de las dos tablas sin comprimir y de los coeficientes. Verifica la exclusión de las 24 redes del [diagnóstico exploratorio](../diagnostico_temporal/trayectorias.csv) y ejecuta los [métodos originales](../../verificacion/estabilidad_gm/metodos.R) para cotejar la estructura de los pares, los intervalos y las pruebas de equivalencia. Al cargarlo con `source("verificacion/estabilidad_gm/comprobar.R")`, quedan disponibles `datos_finos`, `datos_originales` y `resultados_gm`. Esta lista incluye el detalle por bloque, decisión, red, rotación y estrato.
