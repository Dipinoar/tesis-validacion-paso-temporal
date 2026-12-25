# Elección de política con cuotas nuevas

Se compararon dos regresiones ajustadas con las mismas 7.200 decisiones de [desarrollo](../fgt/). Una utiliza las cuotas de entrevista y protección. La otra añade la media y el coeficiente de variación de los grados de la primera muestra. La evaluación abarca **2.400 redes nuevas y 16 combinaciones de cuotas** interiores al dominio de ajuste.

| Mejora al incorporar los grados | Solo cuotas | Con red | Diferencia | IC individual del 95 % |
| --- | ---: | ---: | ---: | ---: |
| A · Ahorro de carga | 889,812 | 889,465 | 0,347 | 0,316 a 0,378 |
| M · Reducción del error absoluto | 6,678 | 5,641 | 1,037 | 0,947 a 1,127 |

La unidad son cruces entre comunidades por mil nodos durante 30 episodios. Se cumplieron los dos criterios de validación. Las regresiones eligieron políticas distintas en 1.785 de las 19.200 decisiones. Los [contrastes](contrastes.csv) se refieren a los promedios de las 16 combinaciones. Los resultados por combinación son descriptivos.

## Síntesis del protocolo

Se fijaron ambas reglas y el análisis antes de generar los desenlaces de validación. El [diseño](diseno.csv.gz) cruza cinco tamaños de red, cinco niveles de dispersión, tres grados medios dirigidos, dos familias y dos proporciones de aristas entre comunidades. Los 300 estratos aportan ocho redes independientes cada uno. Las entrevistas cubren el 6, 7, 8 o 9 % de la población. La saturación es del 65, 72,5, 77,5 u 85 %. Las cuatro rotaciones asignan cuatro combinaciones a cada red, una por nivel de entrevista y de saturación. Cada combinación aparece en 600 redes.

Las [76.800 trayectorias](continua.csv.gz) conservan el emparejamiento de las políticas. Para cada red, combinación y muestra inicial (`l`) se promedian las dos realizaciones dinámicas (`d`) de cada política (`brazo`). Se define $\Delta$ como la carga $Y$ por grado observado (D) menos la carga por nominación con sustitución (K). Se excluyen los 240 controles técnicos.

Sea $p$ la predicción con red y $r$ la predicción basada en cuotas. Cada regla elige K si su predicción es positiva y D en otro caso, y mantiene esa elección durante los 30 episodios. El ahorro es $A=\Delta [\mathbf{1}(p>0)-\mathbf{1}(r>0)]$ y la reducción del error es $M=|\Delta-r|-|\Delta-p|$.

Cada red aporta el promedio de sus ocho decisiones para cada medida. El error estándar es la desviación muestral entre las medias de red dividida por $\sqrt{2400}$. Se exigió que los límites inferiores de **ambos** intervalos bilaterales del 95 % con 2.399 grados de libertad superaran cero antes de redondear.

## Ecuación y ejemplo

El modelo utiliza la fracción entrevistada $m$ (`m_ppm` dividida por un millón), los cupos por entrevista $s$ (`s_pct` dividido por cien), el coeficiente de variación $c$ (`cv0`, con divisor poblacional) y la media de vecinos $k$ (`media0`). La cobertura nominal es $m s$ y aparece en partes por millón como `q_ppm`.

$$
u=(m-0.075)/0.025,\quad v=(s-0.75)/0.15,\quad x=(c-0.56)/0.10,\quad z=(k-28)/10.
$$

Se multiplica el vector $(1,u,v,u^2,v^2,uv,x,z,x^2,z^2,xz,xu,xv,zu,zv)$ por las columnas `continua` y `solo_cuotas` de los [coeficientes registrados](coeficientes.csv) para obtener $p$ y $r$. Las saturaciones del 60 % y 90 % recibieron peso dos durante el ajuste, y las demás, peso uno. En la regresión con red se penalizó la suma de cuadrados de los últimos nueve coeficientes con multiplicador uno. La regresión de cuotas se ajustó por separado con los seis primeros términos.

Con 8 % de entrevistas y 6,2 % de protección, la saturación es del 77,5 %. La regresión de cuotas predice 0,514 y elige K. Si el CV es 0,56, la ecuación con red predice −3,779 con 20 vecinos de media y elige D. Con 37 vecinos predice 4,753 y elige K.

## Reproducción

Desde la raíz del repositorio, con R base 4.5.1, ejecutar

```sh
Rscript --vanilla verificacion/continua/comprobar.R
```

El [verificador](../../verificacion/continua/comprobar.R) reconstruye los coeficientes a partir del piloto y el desarrollo ordinario. Aplica a las redes nuevas los ajustes registrados, verifica los pares y contrasta las estimaciones con las publicadas. El [análisis original](../../verificacion/continua/metodos.R) usa `tools::sha256sum` para cotejar los coeficientes. Las tablas por decisión, red y cuota se generan en memoria.

El registro interno del 23 de diciembre de 2026 conserva la huella SHA-256 del protocolo original `cd414209675258da2775993788438aa259e2de84d29f083af617687c5bed8303`. Este texto resume ese protocolo. La huella SHA-256 de la tabla de trayectorias descomprimida es `2a41c0a500d021c8869705c0782d11df20fd8bfaa3419adc207919bcea10b662`.
