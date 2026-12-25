# Plan de equivalencia entre pasos temporales

Síntesis del protocolo interno del 24 de diciembre de 2026. El plan se fijó antes de generar la malla fina, con conocimiento de los estudios originales y de un diagnóstico exploratorio de 144 trayectorias. Se excluyeron las 24 redes de ese diagnóstico. La huella SHA-256 del documento original `PROTOCOLO.md` es `5f1cc8463aee52c3d6ffc083a5d7dbdbab55fdf8ade9ef62a594a04458105daf`.

## Diseño pareado

Se comparan los pasos 0,025 y 0,0125 hasta el horizonte 200, con 8.000 y 16.000 pasos respectivamente. Se mantienen los 30 episodios, la renovación cada 6,675 unidades, la red, las entrevistas, la protección y las semillas inicial y dinámica. El cambio del instante de uso de los números aleatorios introduce variación de Monte Carlo.

La carga $Y$ cuenta los cruces acumulados entre comunidades por mil nodos. Para cada secuencia de entrevistas y cuota se promedian dos realizaciones dinámicas por política. La diferencia $\Delta=\bar{Y}(D)-\bar{Y}(K)$ es positiva cuando la nominación con sustitución (K) reduce la carga frente a la selección por grado entre entrevistados (D).

Los 100 estratos de G cruzan cinco tamaños de red, cinco niveles de CV objetivo, dos familias de grados y dos mezclas entre comunidades. En M se incorpora además el grado medio 8, 12 o 16 y se obtienen 300 estratos. Se calcula cada contraste en ambas mallas y se resta la estimación original a la fina dentro de cada unidad.

- **G, 8.000 pares.** Cada estrato incluye cinco bloques Z con una red de grado 8 y otra de grado 16. Se entrevista al 10 % y se protege al 7,5 %. En cada red se promedian las dos diferencias $\Delta$ de las secuencias de entrevistas. En cada bloque se resta el promedio de grado 8 al de grado 16. Se promedian los cinco cambios por estrato.
- **M, 67.200 pares.** Se seleccionan siete de las ocho redes por estrato mediante sus identificadores, sin consultar las cargas individuales. Se cruzan cuatro cuotas de entrevistas (6 %, 7 %, 8 % y 9 %) y cuatro saturaciones (65 %, 72,5 %, 77,5 % y 85 %). Las 16 combinaciones se distribuyen en cuatro rotaciones de cuatro cuotas, con 525 redes por combinación. En cada estrato, tres rotaciones tienen dos redes cada una y la restante tiene una.
- Para cada secuencia y cuota se calcula $M=|\Delta-r|-|\Delta-p|$ después de promediar las realizaciones dinámicas. La predicción $r$ usa solo las cuotas y $p$ agrega la media y el CV de los grados de la primera muestra. Se mantienen los [coeficientes originales](../continua/coeficientes.csv) sin reajuste. Se promedian las ocho observaciones de M por red. Luego se promedian los cambios por rotación dentro del estrato y se asigna el mismo peso a las cuatro medias. Cada combinación de estrato y rotación recibe peso 1/1.200, repartido entre sus redes.

Los 240 controles históricos quedan fuera del análisis. Se conservan las extinciones y los extremos válidos. Se exige completar y verificar todos los pares antes del único análisis conjunto, sin imputar desenlaces, sustituir redes ni ampliar la muestra según los resultados.

## Precisión y decisión conjunta

Se da igual peso a los $H$ estratos. En cada estrato $h$ se calcula la varianza muestral $s_h^2$ de los $k$ cambios por bloque para G ($H=100$, $k=5$) o de los $k$ cambios medios por rotación para M ($H=300$, $k=4$). El error estándar es $\sqrt{V}$ y los grados de libertad se aproximan por Welch–Satterthwaite con máximo de 100.

$$
a_h=\frac{s_h^2}{kH^2},\qquad V=\sum_h a_h,\qquad
\nu=\min\left(100,\frac{V^2}{\sum_h a_h^2/(k-1)}\right).
$$

Se aplican dos pruebas unilaterales al 5 % por contraste. Se declara equivalencia conjunta si los intervalos t individuales del 90 %, antes del redondeo, quedan estrictamente dentro de (−1, +1) para G y (−0,10, +0,10) para M. El valor p conjunto es el mayor de los cuatro valores p unilaterales. El nivel del 90 % corresponde a cada intervalo por separado. Se suspende el dictamen si la dispersión total de algún contraste es nula o incalculable.

La planificación supuso cambios de magnitud 0,25 en G y 0,025 en M, con desviaciones de 4,5 en G y 1,0 o 1,2 en M. La cota inferior de potencia conjunta, calculada como la suma de las potencias marginales menos uno con mínimo cero, fue del 92,7 % o del 83,7 % según el escenario. Si ambos cambios alcanzaran la mitad de sus márgenes, la cota del escenario central bajaría al 49,7 %.
