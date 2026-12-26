# Trayectorias y propiedades de las redes

Estos resúmenes describen redes y desenlaces ya contabilizados. Desde la raíz del repositorio, con R base, ejecuta

```sh
Rscript --vanilla verificacion/descriptivos.R
```

El [programa](../../verificacion/descriptivos.R) imprime los principales resultados. Al ejecutarlo mediante `source("verificacion/descriptivos.R")` quedan disponibles las tablas completas en memoria.

## Actividad y carga acumulada · Figura 4.1

`dinamica` reúne 21 cortes de actividad y cruces por mil nodos en 960 grafos de [nominación](../nominacion/). Se promediaron las cuatro realizaciones de cada grafo antes de promediar entre grafos. [Sin protección](sin_proteccion.csv) aporta los cruces acumulados del brazo 0 de los archivos originales `landmarks.parquet`. Las tres políticas con protección al 7,5 % usan las [trayectorias publicadas](../nominacion/tablas/trayectorias_r4.csv). La [actividad](../nominacion/tablas/matriz_temporal_campanas.csv) incluye todos los nodos activos. Las mediciones cada diez unidades de tiempo no permiten distinguir el efecto inmediato de cada renovación, programada cada 6,675 unidades.

## Estructura · Tabla 4.14

`propiedades` promedia [1.016 grafos de 125.000 nodos](redes.csv.gz) por panel. El CV y el máximo corresponden a la suma de los grados de entrada y salida de cada nodo. La tabla expresa en porcentaje la fracción de aristas recíprocas. Las cuatro últimas filas fijan en 0,56 el CV objetivo de la primera muestra. La composición del catálogo cambia entre paneles.

Los datos de exploración proceden de los resúmenes originales de redes. Para los demás paneles se recuperaron propiedades con las semillas registradas. Saturación y nombres repetidos carecen de huella independiente de la topología. Las tablas permiten recalcular las medias a partir de los resúmenes por grafo.

## Vecinos en la primera muestra · Figura 4.15

`vecinos` presenta el porcentaje con al menos *k* vecinos distintos en cada familia. Los [histogramas](entrevistas.csv.gz) corresponden a las dos muestras por grafo de la [reserva a cuota fija](../ampliacion_cv/) con CV objetivo de 0,56, incluidos los cinco tamaños. En `hist0` y `hist1` la primera frecuencia corresponde a cero vecinos. El programa coteja el tamaño, la suma y la suma de cuadrados de cada muestra con la reserva. Las 320 muestras reciben igual peso y describen a los entrevistados reclutados por vínculos.
