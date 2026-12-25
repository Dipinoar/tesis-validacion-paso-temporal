# Diagnóstico temporal en dos combinaciones de cuotas

La tabla B.2 de la tesis compara los pasos 0,025 y 0,0125 en 24 redes de 125.000 nodos con CV objetivo de 0,56. Se eligió la primera red por identificador de cada combinación de familia, mezcla y grado. Se conservaron la primera secuencia de entrevistas, dos realizaciones dinámicas y los mismos planes de protección.

* En la [reserva de F, G y T](../fgt/) se usaron entrevistas al 10 % y protección al 7,5 %. Doce redes y cuatro políticas aportan 96 pares.
* En la [validación de la ecuación](../continua/) se usaron entrevistas al 8 % y protección al 6,2 %, la combinación de mayor ahorro observado. Doce redes y dos políticas aportan 48 pares.

[Trayectorias](trayectorias.csv) contiene los conteos de cruces por política en ambos pasos. Solo las 144 trayectorias refinadas se añaden al total de la tesis. El [resumen](resumen.csv) expresa los cambios como malla fina menos original en cruces por mil. G y T se calculan en cuatro bloques. F, el ahorro A y la reducción del error M se calculan en doce redes. La concordancia de signos excluye las unidades con dos aportes nulos.

El diagnóstico fue exploratorio. El cambio de paso también modifica la asignación de números aleatorios al tiempo físico. La [evaluación de equivalencia de G y M](../estabilidad_gm/) excluyó estas 24 redes.

Desde la raíz del repositorio, con R base 4.5 o posterior, el programa reconstruye la selección y las predicciones, coteja los 144 conteos originales y verifica los cinco contrastes.

```sh
Rscript --vanilla verificacion/diagnostico_temporal.R
```
