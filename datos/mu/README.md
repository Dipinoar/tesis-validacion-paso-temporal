# Validación de la corrección por mezcla entre comunidades

Se aplicó la [ecuación continua](../continua/#ecuación-y-ejemplo) sin reajustar sus [coeficientes](../continua/coeficientes.csv) en **1.800 redes independientes**. La corrección con mezcla estimada redujo el error absoluto medio de 2,650 a 1,659 cruces por mil nodos (37,4 %). Con mezcla conocida el error fue 1,651. Estas medias globales son descriptivas. Los factores positivos preservaron las 14.400 elecciones entre grado observado (D) y nominación con sustitución (K).

## Cinco condiciones del protocolo

| Mezcla | Corrección | Cambio en el error | Media | IC individual del 95 % |
| ---: | --- | --- | ---: | ---: |
| 15 % | Conocida | Reducción | 1,821 | 1,761 a 1,880 |
| 15 % | Estimada | Reducción | 1,812 | 1,754 a 1,869 |
| 25 % | Conocida | Reducción | 1,179 | 1,095 a 1,263 |
| 25 % | Estimada | Reducción | 1,171 | 1,085 a 1,256 |
| 20 % | Estimada | Aumento | 0,0095 | 0,0059 a 0,0131 |

Se cumplieron los [cinco contrastes](contrastes.csv) fijados antes de simular. Se exigieron límites inferiores mayores que cero para las cuatro reducciones y un límite superior menor que 0,10 para el aumento al 20 %, donde el factor conocido es uno. Cada intervalo t usa 600 medias de red y 599 grados de libertad. La prueba conjunta de intersección y unión toma el mayor valor p unilateral y lo compara con 0,025. La conclusión abarca la media de las 16 combinaciones de cuotas en cada mezcla.

## Medición y cálculo

La mezcla μ es la proporción de aristas dirigidas entre comunidades. Se multiplicó la predicción original por μ/0,20 o por su versión estimada. La estimación divide las aristas entre comunidades (`externas`) por todas las aristas incidentes (`aristas`) en las personas que D habría protegido en el primer episodio. Cada arista se cuenta una vez, incluso si se seleccionaron ambos extremos. Esta medición previa a la decisión requiere conocer la dirección del vínculo y la comunidad de cada extremo. El protocolo conserva la predicción original si alguno de los dos conteos es cero. Ninguna decisión requirió ese respaldo.

El [diseño](diseno.csv.gz) asigna cuatro combinaciones por red y 150 redes por combinación y mezcla. Las [57.600 trayectorias](mu.csv.gz) excluyen 240 controles técnicos. En cada combinación y secuencia de entrevistas (`l`) se promedian las dos realizaciones dinámicas (`d`) de cada política antes de restar la carga con K de la carga con D. La carga `Y` cuenta cruces por mil nodos en 30 episodios. Para cada predicción se calcula el error absoluto frente a esa diferencia. Se comparan los errores en la misma decisión y se promedian los ocho cambios de cada red.

## Reproducción

Desde la raíz del repositorio, con R base 4.5 o posterior, ejecutar

```sh
Rscript --vanilla verificacion/mu/comprobar.R
```

El [verificador](../../verificacion/mu/comprobar.R) comprueba las huellas de ambas tablas comprimidas y de los coeficientes, aplica el [análisis registrado](../../verificacion/mu/metodos.R) y coteja los cinco contrastes. Las tablas por decisión, red y combinación se reconstruyen en memoria.

Este texto resume el protocolo del 25 de diciembre de 2026, con huella SHA-256 `2e3de9755d7ae367ad123c550a8ab0e661baf8acbcf610b9c8d1ec04ad739ea1`. La huella de la tabla de trayectorias descomprimida es `4b1ac3856502e5917440b7c40786bdecf6f530028341ea0fdb48d1eed21938f6`.
