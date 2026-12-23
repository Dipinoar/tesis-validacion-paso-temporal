# CV y media inicial a cuota fija

Con entrevistas al **10 %** y protección al **7,5 %**, la regla combinada R redujo los cruces entre comunidades en 4,266 por mil nodos frente al grado fijo D y en 1,505 frente a la nominación fija K. Las dos comparaciones proceden de los 1.440 grafos de la reserva. La [prueba anterior del corte de 0,40](../evaluacion_cv/) usó otros grafos.

La regla elige K cuando $119{,}228557\,\mathrm{CV}_0 + 2{,}141108\,\bar{k}_0 > 126{,}917635$. En los demás casos elige D. El CV y el promedio de vecinos se observan en la entrevista inicial. La decisión se mantiene durante 30 episodios. La [regla F](../fgt/) estudia cómo cambia la decisión al variar las cuotas.

| Comparación en la reserva | Ahorro por mil | Límite inferior unilateral del 97,5 % |
| --- | ---: | ---: |
| Grado menos R | 4,266 | 4,199 |
| Nominación menos R | 1,505 | 1,451 |
| Corte de CV de 0,56 menos R | 0,041 | 0,016 |

El [plan previo a la apertura de la reserva](plan_previo.md) fija la secuencia de pruebas. En [contrastes.csv](contrastes.csv), C designa el corte de 0,56 y cada par de letras indica la primera carga menos la segunda. La fila `dif` compara D con K de manera descriptiva.

## Datos y reproducción

- [Desarrollo](exploracion.csv.gz) incluye 3.520 muestras en 1.760 grafos al 7,5 % y 400 muestras adicionales al 7 % y 8 % en 100 de esos grafos. Estas coberturas adicionales se usan para el análisis descriptivo.
- [Reserva](reserva.csv.gz) contiene 2.880 muestras en 180 estratos con ocho grafos por estrato. Los contrastes promedian las dos muestras de cada grafo antes de estimar la variación dentro de cada estrato.

Cada fila identifica un grafo, una muestra y una cobertura. `M`, `S` y `Q` son el número de entrevistados, la suma y la suma de cuadrados de sus números de vecinos. Para cada política, `cruces_D` y `cruces_K` acumulan dos réplicas y el sufijo `_d0` identifica la primera. La segunda se obtiene por resta. Las columnas `D` y `K` dan el promedio por mil nodos y `dif` su diferencia. Las 6.800 filas representan 27.200 trayectorias.

Desde la raíz del repositorio, ejecuta

```sh
Rscript --vanilla verificacion/ampliacion_cv.R
```

El [programa](../../verificacion/ampliacion_cv.R) reproduce la selección por validación cruzada, los coeficientes, el panel de coberturas y los seis contrastes. También comprueba las 563 muestras en las que las dos réplicas favorecieron políticas diferentes. Solo requiere R base.
