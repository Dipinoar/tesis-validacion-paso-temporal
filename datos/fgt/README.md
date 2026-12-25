# Información inicial, conectividad y renovación

La regla F ajusta la elección entre grado observado (D) y nominación con sustitución (K) a **15 combinaciones de cuotas**. G y T se evaluaron con 10 % de entrevistas y 7,5 % de protección. El desenlace $Y$ cuenta cruces entre comunidades por mil nodos en 30 episodios. Una diferencia $\Delta=Y(D)-Y(K)$ positiva favorece a K.

| Contraste en la reserva | Estimación | Intervalo bilateral | Nivel |
| --- | ---: | ---: | ---: |
| F · Carga de la tabla de cuotas menos carga de la regla local | 0,320 | 0,303 a 0,337 | 98,33 % |
| G · Diferencia de $\Delta$ entre grado medio 16 y 8 | 11,473 | 11,206 a 11,741 | 99 % |
| T · $\Delta$ habitual menos $\Delta$ con prioridad a personas nunca protegidas | −4,212 | −4,422 a −4,003 | 98,33 % |

Las tres pruebas cumplieron los criterios del [plan de análisis](plan.md). En F, el ahorro medio quedó por debajo del margen de un cruce por mil. El [desglose por cuota](ganancia_f.csv) es descriptivo. El [detalle de G y T](contexto_gt.csv) y los [contrastes](contrastes.csv) conservan la precisión del análisis.

Como referencia descriptiva, un oráculo que elige después de observar la carga media de las dos muestras de cada grafo y combinación de cuotas habría ahorrado 0,344 cruces por mil frente a la tabla. La regla F recuperó el 93,0 % de esa ganancia. Permitir al oráculo elegir por separado en cada muestra eleva la referencia a 0,365.

## Regla de decisión

Sean $m$ la fracción entrevistada, $q$ la fracción protegida y $s=q/m$ la saturación. La primera muestra aporta el coeficiente de variación $\mathrm{CV}_0$ y la media de vecinos $\bar{k}_0$. La regresión lineal múltiple ponderada usa las transformaciones

$$
x=(\mathrm{CV}_0-0.56)/0.10,\quad z=(\bar{k}_0-28)/10,\quad
u=(m-0.075)/0.025,\quad v=(s-0.75)/0.15.
$$

La ecuación con coeficientes redondeados es

$$
\begin{aligned}
\widehat{\Delta}={}&a_{m,s}+7.86371x+4.83520z+1.23331x^2-0.65557z^2+1.55592xz\\
&+4.87103xu+4.92772xv+2.02251zu-0.93675zv.
\end{aligned}
$$

Se elige **K** si $\widehat{\Delta}>0$ y **D** en otro caso. La penalización ridge de magnitud uno se aplica a los nueve coeficientes comunes. Cada combinación aporta su propio intercepto sin penalizar. En esta tabla las columnas indican la saturación, es decir, los cupos por cada cien entrevistas.

| Entrevistas | 60 % | 70 % | 75 % | 80 % | 90 % |
| --- | ---: | ---: | ---: | ---: | ---: |
| 5 % | −18,53853 | −11,13166 | −6,59527 | −1,53539 | 10,30259 |
| 7,5 % | −23,86026 | −11,72608 | −4,44809 | 3,74364 | 22,94453 |
| 10 % | −28,27912 | −11,02961 | −0,46049 | 11,46210 | 39,53422 |

La [función de predicción](../../verificacion/fgt/regla.R) lee los [coeficientes completos](coeficientes.csv) y admite únicamente las combinaciones estudiadas. La [tabla de comparación](tabla.csv) elige según la diferencia media de desarrollo de cada cuota, sin usar la muestra inicial. En los archivos, `75000_80` representa 7,5 % de entrevistas y 80 % de saturación, equivalentes a 6 % de protección.

Desde la raíz del repositorio, en R, ingresa ambas cuotas como porcentajes de la población. Estas dos muestras de la reserva, redondeadas para el ejemplo, tienen las mismas cuotas y dan decisiones distintas.

```r
source("verificacion/fgt/regla.R")
predecir_F(cv0 = c(0.54834, 0.55876), media0 = c(18.975, 27.982),
           entrevistas_pct = 7.5, proteccion_pct = 6)
#       delta decision
# 1 -1.800225        D
# 2  3.617840        K
```

## Datos y reproducción

- El [piloto](piloto.csv.gz) aporta 28.800 trayectorias y el [desarrollo posterior](desarrollo.csv.gz) 30.400. El ajuste usa las 57.600 ordinarias, que producen 7.200 decisiones. Las 1.600 del refuerzo X corresponden a la planificación de G.
- La [reserva independiente](reserva.csv.gz) aporta 57.600 trayectorias ordinarias en 1.200 grafos y 8.000 adicionales en otros 1.000 grafos para G. Cada uno de los 100 estratos de G aporta seis bloques. Las comparaciones de F usan 7.200 decisiones nuevas.
- Cada fila representa una trayectoria. `grafo` identifica la red, `l` la entrevista inicial, `d` la réplica dinámica y `brazo` la política. DN y KN aplican la prioridad a personas nunca protegidas. Las columnas `m_ppm` y `q_ppm` expresan entrevistas y protección en partes por millón y `s_pct` la saturación en porcentaje. El [diseño](diseno/) permite comprobar las asignaciones.

Para reproducir los resultados desde la raíz del repositorio, con R base, ejecuta

```sh
Rscript --vanilla verificacion/fgt/comprobar.R
```

El [programa](../../verificacion/fgt/comprobar.R) verifica los pares y las asignaciones, reajusta la regresión y la tabla, y coteja las decisiones y los contrastes con las cifras publicadas. Utiliza las rutinas del análisis original adaptadas a los archivos comprimidos. El plan conserva las secciones estadísticas del documento previo a la reserva. Las instrucciones de ejecución se han actualizado para esta publicación.
